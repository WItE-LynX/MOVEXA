import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'expanded_catalogue.dart';

/// The local, fictional Phase 3 catalogue.
///
/// All four v1 content types have six original titles. No third-party title,
/// poster, logo or metadata is included. The catalogue is const so it can be
/// shared by Home, Search, My List, detail pages and the readers without any
/// network access.
class MockCatalogue {
  MockCatalogue._();

  static const Map<ContentType, List<MediaTitle>> _baseByType =
      <ContentType, List<MediaTitle>>{
    ContentType.anime: <MediaTitle>[
      MediaTitle(
        id: 'astra-vale',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2025-04-06',
        dubLanguages: <String>['English', 'Hindi'],
        subtitleLanguages: <String>['English', 'Hindi', 'Spanish'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'netflix'],
        title: 'Astra Vale',
        tagline: 'Every dawn, the map redraws itself.',
        synopsis:
            'A courier charts a valley that rewrites its roads every morning. '
            'When a route appears that no one has walked, she follows it.',
        type: 'TV',
        year: 2025,
        rating: 8.7,
        genres: <String>['Fantasy', 'Adventure', 'Isekai'],
        artIndex: 0,
      ),
      MediaTitle(
        id: 'neon-koi',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2024-10-12',
        dubLanguages: <String>['English', 'Japanese'],
        subtitleLanguages: <String>['English', 'Spanish', 'Portuguese'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'prime'],
        title: 'Neon Koi',
        tagline: 'A stolen song is still a clue.',
        synopsis:
            'A detective follows a melody through a rain-soaked megacity and '
            'finds a network of listeners who remember a different skyline.',
        type: 'TV',
        year: 2024,
        rating: 8.4,
        genres: <String>['Sci-Fi', 'Mystery', 'Cyberpunk'],
        artIndex: 1,
      ),
      MediaTitle(
        id: 'glass-horizon',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2026-01-09',
        dubLanguages: <String>['English'],
        subtitleLanguages: <String>['English', 'Hindi', 'French'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'disney'],
        title: 'Glass Horizon',
        tagline: 'The last observatory is still listening.',
        synopsis:
            'Two rivals crew a frozen observatory above an ocean that reflects '
            'tomorrow. One signal could end their argument, or start a war.',
        type: 'TV',
        year: 2026,
        rating: 8.9,
        genres: <String>['Drama', 'Sci-Fi', 'Space'],
        artIndex: 2,
      ),
      MediaTitle(
        id: 'static-bloom',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2023-07-21',
        dubLanguages: <String>[],
        subtitleLanguages: <String>['English', 'Japanese'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'hulu'],
        title: 'Static Bloom',
        tagline: 'The call is coming from a town that vanished.',
        synopsis:
            'A late-night radio host starts receiving calls from a town erased '
            'from every map. The callers only want one thing: to be remembered.',
        type: 'TV',
        year: 2023,
        rating: 8.1,
        genres: <String>['Mystery', 'Supernatural', 'Thriller'],
        artIndex: 3,
        adultRated: true,
      ),
      MediaTitle(
        id: 'vermilion-sky',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2025-08-15',
        dubLanguages: <String>['English', 'Hindi', 'Tamil'],
        subtitleLanguages: <String>['English', 'Hindi', 'Tamil', 'Telugu'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'jiohotstar'],
        title: 'Vermilion Sky',
        tagline: 'The blade remembers what the hand forgets.',
        synopsis: 'A swordsmith’s apprentice inherits a blade that carries the '
            'memories of everyone it has ever protected.',
        type: 'TV',
        year: 2025,
        rating: 8.6,
        genres: <String>['Action', 'Fantasy', 'Shonen'],
        artIndex: 4,
      ),
      MediaTitle(
        id: 'moonlit-diner',
        kind: 'Anime (Japan)',
        origin: 'Japan',
        releaseDate: '2024-03-02',
        dubLanguages: <String>['English'],
        subtitleLanguages: <String>['English', 'Japanese'],
        translationLanguages: <String>[],
        providerIds: <String>['crunchyroll', 'netflix'],
        title: 'Moonlit Diner',
        tagline: 'Open late. Stories later.',
        synopsis: 'Regulars at a twenty-four-hour diner trade tall tales over '
            'impossible omelettes, and the cook quietly keeps every promise.',
        type: 'TV',
        year: 2024,
        rating: 8.0,
        genres: <String>['Slice of Life', 'Comedy', 'Romance'],
        artIndex: 5,
      ),
    ],
    ContentType.movieTv: <MediaTitle>[
      MediaTitle(
        id: 'last-cartographer',
        origin: 'United Kingdom',
        releaseDate: '2025-11-07',
        dubLanguages: <String>['English', 'Hindi', 'French'],
        subtitleLanguages: <String>['English', 'Hindi'],
        translationLanguages: <String>[],
        providerIds: <String>['netflix', 'prime', 'paramount', 'sonyliv'],
        title: 'The Last Cartographer',
        tagline: 'Some borders are drawn in memory.',
        synopsis:
            'A mapmaker returns to a border town that no longer appears on '
            'official charts. The residents remember him, but not his name.',
        type: 'Movie',
        year: 2025,
        rating: 8.8,
        genres: <String>['Adventure', 'Drama', 'Action', 'Fantasy'],
        artIndex: 6,
        episodes: 1,
        status: 'Released',
        audio: 'English',
      ),
      MediaTitle(
        id: 'midnight-transit',
        origin: 'United States',
        releaseDate: '2024-09-20',
        dubLanguages: <String>['English'],
        subtitleLanguages: <String>['English', 'Spanish'],
        translationLanguages: <String>[],
        providerIds: <String>['netflix', 'hbo', 'peacock'],
        title: 'Midnight Transit',
        tagline: 'The last train knows where you live.',
        synopsis:
            'A night-shift conductor notices that one carriage always has the '
            'same passengers, even when the train leaves from a different city.',
        type: 'Series',
        year: 2024,
        rating: 8.5,
        genres: <String>['Thriller', 'Mystery', 'Crime'],
        artIndex: 7,
        episodes: 8,
        audio: 'English',
        adultRated: true,
      ),
      MediaTitle(
        id: 'orbit-of-us',
        origin: 'United States',
        releaseDate: '2026-02-14',
        dubLanguages: <String>['English', 'Hindi'],
        subtitleLanguages: <String>['English', 'Hindi', 'German'],
        translationLanguages: <String>[],
        providerIds: <String>[
          'prime',
          'apple',
          'disney',
          'sonyliv',
          'jiohotstar'
        ],
        title: 'Orbit of Us',
        tagline: 'Two people, one long way home.',
        synopsis:
            'A mechanic and a pilot spend a year repairing a station between '
            'orbits. The silence outside makes room for everything unsaid.',
        type: 'Movie',
        year: 2026,
        rating: 8.2,
        genres: <String>['Romance', 'Sci-Fi', 'Family'],
        artIndex: 0,
        episodes: 1,
        status: 'Released',
        audio: 'English',
      ),
      MediaTitle(
        id: 'salt-and-starlight',
        origin: 'United Kingdom',
        releaseDate: '2023-06-11',
        dubLanguages: <String>['English'],
        subtitleLanguages: <String>['English'],
        translationLanguages: <String>[],
        providerIds: <String>['hulu', 'peacock', 'zee5'],
        title: 'Salt & Starlight',
        tagline: 'A coastal town keeps its own time.',
        synopsis:
            'Three families share a harbour, a festival and a secret that has '
            'outlived every boat in the marina.',
        type: 'Series',
        year: 2023,
        rating: 8.7,
        genres: <String>['Drama', 'Romance', 'Comedy'],
        artIndex: 1,
        episodes: 10,
        audio: 'English',
      ),
      MediaTitle(
        id: 'quiet-engine',
        origin: 'United States',
        releaseDate: '2025-05-30',
        dubLanguages: <String>['English', 'Hindi', 'Japanese'],
        subtitleLanguages: <String>['English', 'Hindi'],
        translationLanguages: <String>[],
        providerIds: <String>['netflix', 'paramount', 'apple', 'zee5'],
        title: 'The Quiet Engine',
        tagline: 'The machine only works when no one watches.',
        synopsis:
            'An engineer is hired to wake a silent engine beneath a desert '
            'town. The machine has other plans for its first day back.',
        type: 'Movie',
        year: 2025,
        rating: 8.9,
        genres: <String>['Sci-Fi', 'Drama', 'Thriller'],
        artIndex: 2,
        episodes: 1,
        status: 'Released',
        audio: 'English',
      ),
      MediaTitle(
        id: 'hollow-season',
        origin: 'United States',
        releaseDate: '2024-10-31',
        dubLanguages: <String>[],
        subtitleLanguages: <String>['English', 'Spanish'],
        translationLanguages: <String>[],
        providerIds: <String>['hbo', 'hulu'],
        title: 'Hollow Season',
        tagline: 'The town is empty. The festival is not.',
        synopsis:
            'A documentary crew arrives for a harvest festival and finds the '
            'streets decorated, the tables set, and every house abandoned.',
        type: 'Series',
        year: 2024,
        rating: 8.1,
        genres: <String>['Horror', 'Mystery', 'Supernatural'],
        artIndex: 3,
        episodes: 6,
        audio: 'English',
      ),
    ],
    ContentType.manga: <MediaTitle>[
      MediaTitle(
        id: 'ink-and-iron',
        kind: 'Manga',
        colour: 'Black and white',
        demographic: 'Seinen',
        origin: 'Japan',
        releaseDate: '2024-02-18',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Hindi'],
        providerIds: <String>[],
        title: 'Ink & Iron',
        tagline: 'Every tattoo tells the truth.',
        synopsis:
            'A tattooist inks spells that only the guilty can see. When a '
            'stranger asks for a blank page, the shop goes quiet.',
        type: 'Manga',
        year: 2024,
        rating: 8.6,
        genres: <String>['Fantasy', 'Mystery', 'Action'],
        artIndex: 4,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'lantern-keep',
        kind: 'Manga',
        colour: 'Full colour',
        demographic: 'Shonen',
        origin: 'Japan',
        releaseDate: '2025-01-25',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Spanish'],
        providerIds: <String>[],
        title: 'The Lantern Keep',
        tagline: 'Some ships sail between worlds.',
        synopsis: 'A lighthouse keeper guides vessels that never appear on the '
            'horizon. One night, a ship arrives carrying someone she knows.',
        type: 'Manga',
        year: 2025,
        rating: 8.8,
        genres: <String>['Fantasy', 'Adventure', 'Shonen'],
        artIndex: 5,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'paper-dragons',
        kind: 'Manga',
        colour: 'Black and white',
        demographic: 'All ages',
        origin: 'Japan',
        releaseDate: '2023-11-03',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English'],
        providerIds: <String>[],
        title: 'Paper Dragons',
        tagline: 'Fold a wish. Wake a beast.',
        synopsis:
            'A girl who cannot sleep folds origami animals that come alive '
            'after midnight. They are friendly, hungry and very hard to hide.',
        type: 'Manga',
        year: 2023,
        rating: 8.3,
        genres: <String>['Adventure', 'Slice of Life', 'Comedy'],
        artIndex: 6,
        status: 'Completed',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'afterglow-alley',
        kind: 'Manga',
        colour: 'Full colour',
        demographic: 'Josei',
        origin: 'Japan',
        releaseDate: '2024-06-08',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Hindi', 'French'],
        providerIds: <String>[],
        title: 'Afterglow Alley',
        tagline: 'A bowl of noodles, a spoonful of memory.',
        synopsis:
            'A night-market cook serves memories as noodles. Her regulars keep '
            'ordering the same year, and she keeps running out of it.',
        type: 'Manga',
        year: 2024,
        rating: 8.5,
        genres: <String>['Slice of Life', 'Romance', 'Shojo'],
        artIndex: 7,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'thornfield',
        kind: 'Manga',
        colour: 'Black and white',
        demographic: 'Seinen',
        origin: 'Japan',
        releaseDate: '2025-09-19',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'French'],
        providerIds: <String>[],
        title: 'Thornfield',
        tagline: 'The school grows a new corridor every term.',
        synopsis:
            'A boarding school adds a corridor each term. Two students decide '
            'to map it before the next one appears.',
        type: 'Manga',
        year: 2025,
        rating: 8.2,
        genres: <String>['Mystery', 'Horror', 'Seinen'],
        artIndex: 0,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
        adultRated: true,
      ),
      MediaTitle(
        id: 'blue-hour',
        kind: 'Manga',
        colour: 'Black and white',
        demographic: 'Shojo',
        origin: 'Japan',
        releaseDate: '2026-03-27',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Hindi'],
        providerIds: <String>[],
        title: 'Blue Hour',
        tagline: 'Capture the city before sunrise.',
        synopsis:
            'Two photographers race across a sleeping city to photograph the '
            'same impossible light. Only one of them knows why it appears.',
        type: 'Manga',
        year: 2026,
        rating: 8.7,
        genres: <String>['Drama', 'Romance', 'Josei'],
        artIndex: 1,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
    ],
    ContentType.novel: <MediaTitle>[
      MediaTitle(
        id: 'ashes-of-aether',
        kind: 'Western fiction',
        origin: 'United States',
        releaseDate: '2025-07-04',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Hindi', 'German'],
        providerIds: <String>[],
        title: 'Ashes of Aether',
        tagline: 'The last bottle is never for sale.',
        synopsis:
            'A disgraced alchemist sells the final bottle of a dead element to '
            'a buyer who knows exactly what it can unmake.',
        type: 'Novel',
        year: 2025,
        rating: 8.9,
        genres: <String>['Fantasy', 'Adventure', 'Romance', 'Young Adult'],
        artIndex: 2,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'ninth-door',
        kind: 'Western fiction',
        origin: 'United Kingdom',
        releaseDate: '2024-04-13',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English'],
        providerIds: <String>[],
        title: 'The Ninth Door',
        tagline: 'Eight doors. One guest too many.',
        synopsis:
            'A hotel has eight doors and a guest who keeps finding a ninth. '
            'The manager is beginning to suspect the guest is not the problem.',
        type: 'Novel',
        year: 2024,
        rating: 8.4,
        genres: <String>['Mystery', 'Horror', 'Thriller'],
        artIndex: 3,
        status: 'Completed',
        audio: '—',
        subtitles: '—',
        adultRated: true,
      ),
      MediaTitle(
        id: 'winters-ledger',
        kind: 'Western fiction',
        origin: 'United Kingdom',
        releaseDate: '2023-12-01',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'French'],
        providerIds: <String>[],
        title: 'Winter’s Ledger',
        tagline: 'Some debts outlive the ledger.',
        synopsis:
            'An accountant for a northern court discovers a debt that cannot '
            'be paid in coin, grain or favours.',
        type: 'Novel',
        year: 2023,
        rating: 8.6,
        genres: <String>['Drama', 'Fantasy', 'Historical'],
        artIndex: 4,
        status: 'Completed',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'silent-fleet',
        kind: 'Western fiction',
        origin: 'United States',
        releaseDate: '2026-05-22',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Hindi'],
        providerIds: <String>[],
        title: 'The Silent Fleet',
        tagline: 'The ships came back without their crews.',
        synopsis:
            'A linguist decodes the logs of ships that never returned, and '
            'finds a message addressed to her by name.',
        type: 'Novel',
        year: 2026,
        rating: 8.8,
        genres: <String>['Sci-Fi', 'Mystery', 'Thriller'],
        artIndex: 5,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'field-of-copper',
        kind: 'Western fiction',
        origin: 'Canada',
        releaseDate: '2024-08-16',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'German'],
        providerIds: <String>[],
        title: 'A Field of Copper',
        tagline: 'The orchard grows metal instead of fruit.',
        synopsis:
            'Two sisters inherit an orchard that grows copper leaves. The '
            'village wants the harvest; the sisters want the truth.',
        type: 'Novel',
        year: 2024,
        rating: 8.2,
        genres: <String>['Drama', 'Fantasy', 'Literary'],
        artIndex: 6,
        status: 'Completed',
        audio: '—',
        subtitles: '—',
      ),
      MediaTitle(
        id: 'long-orbit',
        kind: 'Western fiction',
        origin: 'United States',
        releaseDate: '2025-02-28',
        dubLanguages: <String>[],
        subtitleLanguages: <String>[],
        translationLanguages: <String>['English', 'Spanish', 'Hindi'],
        providerIds: <String>[],
        title: 'The Long Orbit',
        tagline: 'A generation ship votes on turning back.',
        synopsis: 'The ship has been travelling for two hundred years. A new '
            'generation asks whether the destination was ever real.',
        type: 'Novel',
        year: 2025,
        rating: 8.7,
        genres: <String>['Sci-Fi', 'Drama', 'Romance', 'Coming of Age'],
        artIndex: 7,
        status: 'Ongoing',
        audio: '—',
        subtitles: '—',
      ),
    ],
  };

  /// Titles for one section. Adult-flagged titles stay hidden unless Adult
  /// Mode is on; Kids Mode always wins and removes them too (CR-18).
  static List<MediaTitle> forType(
    ContentType type, {
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    final List<MediaTitle> titles = byType[type] ?? const <MediaTitle>[];
    if (adultMode && !kidsMode) return titles;
    return titles
        .where((MediaTitle title) => !title.adultRated)
        .toList(growable: false);
  }

  /// The complete raw pool, including adult-flagged titles. Lookups such as
  /// [entryFor] use this so a saved or deep-linked title still resolves while
  /// visibility is gated by the caller's current mode.
  static List<CatalogueEntry> get all => <CatalogueEntry>[
        for (final ContentType type in ContentType.values)
          for (final MediaTitle title in byType[type] ?? const <MediaTitle>[])
            CatalogueEntry(contentType: type, title: title),
      ];

  static List<CatalogueEntry> visibleAll({
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    if (adultMode && !kidsMode) return all;
    return all
        .where((CatalogueEntry entry) => !entry.title.adultRated)
        .toList(growable: false);
  }

  static CatalogueEntry? entryFor(String id) {
    for (final CatalogueEntry entry in all) {
      if (entry.title.id == id) return entry;
    }
    return null;
  }

  static List<CatalogueEntry> search(
    String query, {
    ContentType? type,
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const <CatalogueEntry>[];
    final List<CatalogueEntry> pool = type == null
        ? visibleAll(kidsMode: kidsMode, adultMode: adultMode)
        : <CatalogueEntry>[
            for (final MediaTitle title in forType(
              type,
              kidsMode: kidsMode,
              adultMode: adultMode,
            ))
              CatalogueEntry(contentType: type, title: title),
          ];
    final List<CatalogueEntry> scored = <CatalogueEntry>[];
    for (final CatalogueEntry entry in pool) {
      final String title = entry.title.title.toLowerCase();
      final String tagline = entry.title.tagline.toLowerCase();
      final String genres = entry.title.genres.join(' ').toLowerCase();
      if (title.contains(needle) ||
          tagline.contains(needle) ||
          genres.contains(needle)) {
        scored.add(entry);
      }
    }
    scored.sort((CatalogueEntry a, CatalogueEntry b) {
      int rank(CatalogueEntry entry) {
        final String title = entry.title.title.toLowerCase();
        if (title.startsWith(needle)) return 0;
        if (title.contains(needle)) return 1;
        if (entry.title.genres.join(' ').toLowerCase().contains(needle)) {
          return 2;
        }
        return 3;
      }

      final int byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      return b.title.rating.compareTo(a.title.rating);
    });
    return scored;
  }

  static List<String> get genres => genresFor();

  static List<String> genresFor({
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    final Set<String> values = <String>{};
    for (final CatalogueEntry entry
        in visibleAll(kidsMode: kidsMode, adultMode: adultMode)) {
      values.addAll(entry.title.genres);
    }
    final List<String> sorted = values.toList()..sort();
    return sorted;
  }

  static List<CatalogueEntry> forGenre(
    String genre, {
    ContentType? type,
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    return visibleAll(kidsMode: kidsMode, adultMode: adultMode)
        .where((CatalogueEntry entry) =>
            (type == null || entry.contentType == type) &&
            entry.title.genres.contains(genre))
        .toList(growable: false);
  }

  /// Batch A2 CR-38: at least 40 original titles per type. The six
  /// handcrafted seeds stay first so existing fixtures remain stable.
  static final Map<ContentType, List<MediaTitle>> byType =
      <ContentType, List<MediaTitle>>{
    for (final ContentType type in ContentType.values)
      type: <MediaTitle>[
        ...?_baseByType[type],
        ...expandedTitlesFor(type),
      ],
  };
}

class CatalogueEntry {
  const CatalogueEntry({required this.contentType, required this.title});

  final ContentType contentType;
  final MediaTitle title;

  String get id => title.id;
}
