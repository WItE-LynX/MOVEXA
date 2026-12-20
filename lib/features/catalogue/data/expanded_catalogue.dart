import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'provider_seed.dart';

/// Batch A2 CR-38: deterministic, original expansion of the local catalogue.
///
/// Every entry is fictional. The data deliberately covers each CR-39 facet
/// (kind, format, origin, colour, demographic, status, audio, year and genre)
/// so no filter can render an empty value. No network, provider, source or
/// third-party metadata is involved.
///
/// Batch A4 CR-57/58 extends this with original profile titles so every rail
/// chip has at least eight real results. The older 40 titles per type stay
/// first, so existing fixtures remain stable.
List<MediaTitle> expandedTitlesFor(ContentType type) {
  switch (type) {
    case ContentType.anime:
      return _anime();
    case ContentType.movieTv:
      return _movies();
    case ContentType.manga:
      return _manga();
    case ContentType.novel:
      return _novels();
  }
}

/// CR-41: three real provider ids for a generated title. The pools contain
/// every supplied provider that carries the type, so the rotation gives every
/// provider page a non-empty local catalogue without inventing a provider.
List<String> _providersFor(List<String> pool, int index) {
  if (pool.isEmpty) return const <String>[];
  const int take = 3;
  return <String>[
    for (int offset = 0; offset < take; offset++)
      pool[(index * take + offset) % pool.length],
  ];
}

const List<String> _animeAdjectives = <String>[
  'Aurelian',
  'Cobalt',
  'Verdant',
  'Hollow',
  'Crimson',
  'Lunar',
  'Static',
  'Opaline',
];
const List<String> _animeNouns = <String>[
  'Meridian',
  'Requiem',
  'Circuit',
  'Orchard',
  'Tempest',
];
const List<String> _movieAdjectives = <String>[
  'Northern',
  'Quiet',
  'Velvet',
  'Parallel',
  'Golden',
  'Midnight',
  'Silver',
  'Distant',
];
const List<String> _movieNouns = <String>[
  'Signal',
  'Bureau',
  'Harbour',
  'Inheritance',
  'Exchange',
];
const List<String> _mangaAdjectives = <String>[
  'Ink',
  'Paper',
  'Neon',
  'Amber',
  'Cloud',
  'Iron',
  'Peach',
  'Moon',
];
const List<String> _mangaNouns = <String>[
  'Alley',
  'Garden',
  'Detective',
  'Kitchen',
  'Constellation',
];
const List<String> _novelAdjectives = <String>[
  'Borrowed',
  'Glass',
  'Hidden',
  'Last',
  'Salt',
  'Copper',
  'Winter',
  'Pale',
];
const List<String> _novelNouns = <String>[
  'Atlas',
  'Archive',
  'Kingdom',
  'Letter',
  'Tide',
];

const List<String> _animeGenres = <String>[
  'Action',
  'Adventure',
  'Comedy',
  'Drama',
  'Fantasy',
  'Sci-Fi',
  'Slice of Life',
  'Mystery',
  'Romance',
  'Supernatural',
  'Thriller',
  'Sports',
  'Mecha',
  'Isekai',
];
const List<String> _movieGenres = <String>[
  'Action',
  'Adventure',
  'Comedy',
  'Crime',
  'Documentary',
  'Drama',
  'Family',
  'Fantasy',
  'Horror',
  'Mystery',
  'Romance',
  'Sci-Fi',
  'Thriller',
  'War',
  'Western',
];
const List<String> _readingGenres = <String>[
  'Action',
  'Adventure',
  'Comedy',
  'Drama',
  'Fantasy',
  'Historical',
  'Horror',
  'Mystery',
  'Romance',
  'Sci-Fi',
  'Slice of Life',
  'Sports',
  'Supernatural',
  'Thriller',
];

List<String> _genres(List<String> pool, int index) {
  final List<String> picked = <String>[
    pool[index % pool.length],
    pool[(index * 5 + 3) % pool.length],
    pool[(index * 7 + 6) % pool.length],
  ];
  return picked.toSet().toList(growable: false);
}

List<MediaTitle> _anime() {
  const List<String> kinds = <String>[
    'Anime (Japan)',
    'Donghua (China)',
    'Korean animation',
    'Western animation',
  ];
  const List<String> origins = <String>[
    'Japan',
    'China',
    'South Korea',
    'United States',
  ];
  const List<String> westernOrigins = <String>[
    'United States',
    'United Kingdom',
    'France',
    'Canada',
    'Germany',
  ];
  const List<String> formats = <String>[
    'TV',
    'TV',
    'Movie',
    'OVA',
    'ONA',
    'Special'
  ];
  const List<String> statuses = <String>['Airing', 'Finished', 'Upcoming'];
  final List<MediaTitle> titles = <MediaTitle>[];
  for (int i = 0; i < 40; i++) {
    final int kindIndex = i % kinds.length;
    final String kind = kinds[kindIndex];
    final String origin = kindIndex == 3
        ? westernOrigins[i % westernOrigins.length]
        : origins[kindIndex];
    final String baseTitle =
        '${_animeAdjectives[i ~/ 5]} ${_animeNouns[i % 5]}';
    final List<String> dub = <String>[];
    if (i % 5 != 0) {
      if (kindIndex == 0) {
        dub.addAll(<String>['Japanese', 'English']);
        if (i % 3 == 0) dub.add('Hindi');
      } else if (kindIndex == 1) {
        dub.addAll(<String>['Chinese', 'English']);
      } else if (kindIndex == 2) {
        dub.addAll(<String>['Korean', 'English']);
      } else {
        dub.addAll(<String>['English', 'Spanish']);
        if (i % 4 == 0) dub.add('French');
      }
    }
    final List<String> subtitles = <String>[
      'English',
      if (i % 2 == 0) 'Hindi',
      if (i % 3 == 0) 'Spanish',
    ];
    titles.add(
      MediaTitle(
        id: 'anime-${i + 1}',
        kind: kind,
        origin: origin,
        releaseDate: '${2008 + (i * 3) % 19}-0${1 + i % 9}-1${i % 9}',
        dubLanguages: dub,
        subtitleLanguages: subtitles,
        providerIds: _providersFor(kAnimeProviderIds, i),
        title: '$baseTitle ${i + 1}',
        tagline: 'A local ${kind.toLowerCase()} story about a map that moves.',
        synopsis:
            'An original ${kind.toLowerCase()} story from $origin. Its heroes '
            'follow a rumour across a landscape that keeps rewriting itself.',
        type: formats[i % formats.length],
        year: 2008 + (i * 3) % 19,
        rating: 6.7 + (i % 21) * 0.12,
        genres: _genres(_animeGenres, i),
        artIndex: i % 12,
        episodes: formats[i % formats.length] == 'Movie' ? 1 : 10 + i % 14,
        status: statuses[i % statuses.length],
        audio: dub.isEmpty ? 'Original' : dub.first,
        subtitles: 'English',
        adultRated: i % 17 == 0,
      ),
    );
  }
  return <MediaTitle>[...titles, ..._profileAnime()];
}

List<MediaTitle> _movies() {
  const List<String> origins = <String>[
    'United States',
    'United Kingdom',
    'India',
    'South Korea',
    'Japan',
    'China',
    'Thailand',
    'Spain',
    'France',
    'Germany',
    'Turkey',
    'Brazil',
  ];
  final Map<String, List<String>> audioByOrigin = <String, List<String>>{
    'United States': <String>['English', 'Spanish', 'French'],
    'United Kingdom': <String>['English', 'Hindi'],
    'India': <String>['Hindi', 'Tamil', 'Telugu', 'English'],
    'South Korea': <String>['Korean', 'English'],
    'Japan': <String>['Japanese', 'English'],
    'China': <String>['Chinese', 'English'],
    'Thailand': <String>['Thai', 'English'],
    'Spain': <String>['Spanish', 'English'],
    'France': <String>['French', 'English'],
    'Germany': <String>['German', 'English'],
    'Turkey': <String>['Turkish', 'English'],
    'Brazil': <String>['Portuguese', 'English'],
  };
  const List<String> formats = <String>['Movie', 'Series', 'Movie', 'Series'];
  const List<String> indiaRegions = <String>[
    'Hindi',
    'South Indian',
    'Other Indian',
  ];
  final List<MediaTitle> titles = <MediaTitle>[];
  for (int i = 0; i < 40; i++) {
    final String origin = origins[i % origins.length];
    final String baseTitle =
        '${_movieAdjectives[i ~/ 5]} ${_movieNouns[i % 5]}';
    final List<String> audio = i % 6 == 0
        ? <String>[]
        : (audioByOrigin[origin] ?? <String>['English']);
    titles.add(
      MediaTitle(
        id: 'movie-${i + 1}',
        origin: origin,
        region: origin == 'India'
            ? indiaRegions[(i ~/ origins.length) % indiaRegions.length]
            : '',
        releaseDate: '${2006 + (i * 5) % 21}-1${i % 2}-0${1 + i % 9}',
        dubLanguages: audio,
        subtitleLanguages: const <String>[
          'English',
          'Spanish',
          'Hindi',
          'French',
        ],
        providerIds: _providersFor(kMovieProviderIds, i),
        title: '$baseTitle ${i + 1}',
        tagline: 'Every city keeps one secret it cannot file away.',
        synopsis:
            'An original film from $origin about a public servant who finds a '
            'second city hidden inside the paperwork of the first.',
        type: formats[i % formats.length],
        year: 2006 + (i * 5) % 21,
        rating: 6.4 + (i % 24) * 0.11,
        genres: _genres(_movieGenres, i),
        artIndex: i % 12,
        episodes: formats[i % formats.length] == 'Movie' ? 1 : 8 + i % 8,
        status: formats[i % formats.length] == 'Movie' ? 'Released' : 'Ongoing',
        audio: audio.isEmpty ? 'Original' : audio.first,
        subtitles: 'English',
        adultRated: i % 19 == 0,
      ),
    );
  }
  return <MediaTitle>[...titles, ..._profileMovies()];
}

List<MediaTitle> _manga() {
  const List<String> kinds = <String>[
    'Manga',
    'Manhwa',
    'Manhua',
    'Comics',
    'Webcomic',
    'Webtoon',
  ];
  final Map<String, List<String>> origins = <String, List<String>>{
    'Manga': <String>['Japan'],
    'Manhwa': <String>['South Korea'],
    'Manhua': <String>['China'],
    'Comics': <String>['United States', 'United Kingdom', 'France'],
    'Webcomic': <String>['United States', 'United Kingdom', 'Canada', 'Brazil'],
    'Webtoon': <String>['South Korea'],
  };
  const List<String> colours = <String>['Black and white', 'Full colour'];
  const List<String> statuses = <String>['Ongoing', 'Completed', 'Hiatus'];
  const List<String> demographics = <String>[
    'Shonen',
    'Shojo',
    'Seinen',
    'Josei',
    'All ages',
  ];
  final List<MediaTitle> titles = <MediaTitle>[];
  for (int i = 0; i < 40; i++) {
    final String kind = kinds[i % kinds.length];
    final List<String> kindOrigins = origins[kind]!;
    final String origin = kindOrigins[i % kindOrigins.length];
    final String baseTitle =
        '${_mangaAdjectives[i ~/ 5]} ${_mangaNouns[i % 5]}';
    titles.add(
      MediaTitle(
        id: 'manga-${i + 1}',
        kind: kind,
        colour: colours[i % colours.length],
        demographic: demographics[i % demographics.length],
        origin: origin,
        releaseDate: '${2007 + (i * 4) % 20}-0${1 + i % 9}-1${i % 9}',
        translationLanguages: <String>[
          'English',
          if (i % 2 == 0) 'Hindi',
          if (i % 3 == 0) 'French',
          if (i % 5 == 0) 'Spanish',
        ],
        title: '$baseTitle ${i + 1}',
        tagline: 'One panel can hold a whole neighbourhood.',
        synopsis:
            'An original $kind from $origin. A quiet shopkeeper chronicles '
            'the people who pass through a street that only exists at dusk.',
        type: kind,
        year: 2007 + (i * 4) % 20,
        rating: 6.6 + (i % 22) * 0.12,
        genres: _genres(_readingGenres, i),
        artIndex: i % 12,
        episodes: 20 + i % 40,
        status: statuses[i % statuses.length],
        audio: 'None',
        subtitles: 'None',
        adultRated: i % 13 == 0,
      ),
    );
  }
  return <MediaTitle>[...titles, ..._profileManga()];
}

List<MediaTitle> _novels() {
  const List<String> kinds = <String>[
    'Light novel',
    'Web novel',
    'Chinese web novel',
    'Korean novel',
    'Western fiction',
  ];
  final Map<String, List<String>> origins = <String, List<String>>{
    'Light novel': <String>['Japan'],
    'Web novel': <String>['United States', 'United Kingdom', 'Canada', 'India'],
    'Chinese web novel': <String>['China'],
    'Korean novel': <String>['South Korea'],
    'Western fiction': <String>[
      'United States',
      'United Kingdom',
      'Canada',
      'France',
      'Germany',
    ],
  };
  const List<String> statuses = <String>['Ongoing', 'Completed', 'Hiatus'];
  final List<MediaTitle> titles = <MediaTitle>[];
  for (int i = 0; i < 40; i++) {
    final String kind = kinds[i % kinds.length];
    final List<String> kindOrigins = origins[kind]!;
    final String origin = kindOrigins[i % kindOrigins.length];
    final String baseTitle =
        '${_novelAdjectives[i ~/ 5]} ${_novelNouns[i % 5]}';
    titles.add(
      MediaTitle(
        id: 'novel-${i + 1}',
        kind: kind,
        origin: origin,
        releaseDate: '${2005 + (i * 3) % 22}-0${1 + i % 9}-0${1 + i % 9}',
        translationLanguages: <String>[
          'English',
          if (i % 2 == 0) 'Hindi',
          if (i % 4 == 0) 'German',
          if (i % 7 == 0) 'Japanese',
        ],
        title: '$baseTitle ${i + 1}',
        tagline: 'Some stories are inherited before they are written.',
        synopsis: 'An original $kind from $origin. A translator receives a '
            'manuscript that changes whenever it is read aloud.',
        type: kind,
        year: 2005 + (i * 3) % 22,
        rating: 6.5 + (i % 23) * 0.12,
        genres: _genres(_readingGenres, i),
        artIndex: i % 12,
        episodes: 12 + i % 30,
        status: statuses[i % statuses.length],
        audio: 'None',
        subtitles: 'None',
        adultRated: i % 15 == 0,
      ),
    );
  }
  return <MediaTitle>[...titles, ..._profileNovels()];
}

class _SampleProfile {
  const _SampleProfile({
    required this.key,
    required this.format,
    required this.kind,
    required this.origin,
    this.region = '',
    required this.audio,
    required this.status,
    required this.genres,
    this.tags = const <String>[],
    this.episodes = 12,
    this.offsetDays = -30,
    this.fixedYear,
    this.inCinemas = false,
    this.newRelease = false,
    this.rating,
    this.colour = '',
    this.demographic = '',
  });

  final String key;
  final String format;
  final String kind;
  final String origin;
  final String region;
  final String audio;
  final String status;
  final List<String> genres;
  final List<String> tags;
  final int episodes;
  final int offsetDays;
  final int? fixedYear;
  final bool inCinemas;
  final bool newRelease;
  final double? rating;
  final String colour;
  final String demographic;
}

String _dateFor(int offsetDays) {
  final DateTime date = DateTime.now().add(Duration(days: offsetDays));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}

List<MediaTitle> _profileTitles(
  List<_SampleProfile> profiles,
  List<String> adjectives,
  List<String> nouns, {
  required String idPrefix,
  required ContentType contentType,
}) {
  final List<MediaTitle> out = <MediaTitle>[];
  for (int p = 0; p < profiles.length; p++) {
    final _SampleProfile profile = profiles[p];
    for (int i = 0; i < 8; i++) {
      final String year = profile.fixedYear?.toString() ??
          _dateFor(profile.offsetDays).substring(0, 4);
      final int yearValue = int.parse(year);
      final String releaseDate = profile.fixedYear == null
          ? _dateFor(profile.offsetDays)
          : '$year-04-1${i % 9}';
      final String adjective = adjectives[(p + i) % adjectives.length];
      final String noun = nouns[(p * 2 + i) % nouns.length];
      final String title = '$adjective $noun ${profile.key} ${i + 1}';
      final bool reading = contentType.isReading;
      out.add(
        MediaTitle(
          id: '$idPrefix-${profile.key}-${i + 1}',
          title: title,
          tagline: reading
              ? 'A local ${profile.kind.toLowerCase()} story from ${profile.origin}.'
              : 'An original ${profile.format.toLowerCase()} from ${profile.origin}.',
          synopsis: reading
              ? 'An original ${profile.kind.toLowerCase()} from ${profile.origin}, '
                  'written for the local MOVEXA catalogue.'
              : 'An original ${profile.format.toLowerCase()} from ${profile.origin}, '
                  'made for the local MOVEXA catalogue.',
          type: profile.format,
          kind: profile.kind,
          origin: profile.origin,
          region: profile.region,
          year: yearValue,
          releaseDate: releaseDate,
          rating: profile.rating ??
              (6.8 + ((p * 7 + i * 3) % 28) * 0.11).clamp(0, 9.8),
          genres: profile.genres,
          artIndex: (p * 3 + i) % 12,
          episodes: profile.episodes,
          status: profile.status,
          audio: reading ? 'None' : profile.audio,
          subtitles: reading ? 'None' : 'English',
          dubLanguages: reading ? const <String>[] : <String>[profile.audio],
          subtitleLanguages:
              reading ? const <String>[] : const <String>['English'],
          translationLanguages:
              reading ? const <String>['English'] : const <String>[],
          colour: profile.colour,
          demographic: profile.demographic,
          tags: profile.tags,
          inCinemas: profile.inCinemas,
          newRelease: profile.newRelease,
        ),
      );
    }
  }
  return out;
}

List<MediaTitle> _profileMovies() {
  const List<_SampleProfile> profiles = <_SampleProfile>[
    _SampleProfile(
      key: 'Bandra',
      format: 'Movie',
      kind: '',
      origin: 'India',
      region: 'Hindi',
      audio: 'Hindi',
      status: 'Released',
      genres: <String>['Drama', 'Romance'],
      tags: <String>['Bollywood', 'Top', 'Popular'],
      episodes: 1,
      offsetDays: -20,
      inCinemas: true,
      newRelease: true,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Kaveri',
      format: 'Movie',
      kind: '',
      origin: 'India',
      region: 'South Indian',
      audio: 'Tamil',
      status: 'Released',
      genres: <String>['Action', 'Drama'],
      tags: <String>['South Indian', 'Top', 'Popular'],
      episodes: 1,
      offsetDays: -14,
      inCinemas: true,
      newRelease: true,
      rating: 8.6,
    ),
    _SampleProfile(
      key: 'Skyline',
      format: 'Movie',
      kind: '',
      origin: 'United States',
      audio: 'English',
      status: 'Released',
      genres: <String>['Action', 'Thriller'],
      tags: <String>['Hollywood', 'Top', 'Popular'],
      episodes: 1,
      offsetDays: -7,
      inCinemas: true,
      newRelease: true,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Shonar',
      format: 'Movie',
      kind: '',
      origin: 'India',
      audio: 'Bengali',
      status: 'Released',
      genres: <String>['Drama'],
      tags: <String>['Bengali', 'Popular'],
      episodes: 1,
      offsetDays: -3,
      newRelease: true,
      rating: 7.9,
    ),
    _SampleProfile(
      key: 'Sarson',
      format: 'Movie',
      kind: '',
      origin: 'India',
      audio: 'Punjabi',
      status: 'Released',
      genres: <String>['Comedy', 'Drama'],
      tags: <String>['Punjabi', 'Popular'],
      episodes: 1,
      offsetDays: -2,
      newRelease: true,
      rating: 7.8,
    ),
    _SampleProfile(
      key: 'Seoul',
      format: 'Series',
      kind: '',
      origin: 'South Korea',
      audio: 'Korean',
      status: 'Airing',
      genres: <String>['Drama', 'Romance'],
      tags: <String>['Top', 'Popular'],
      episodes: 16,
      offsetDays: -5,
      newRelease: true,
      rating: 8.8,
    ),
    _SampleProfile(
      key: 'Jade',
      format: 'Series',
      kind: '',
      origin: 'China',
      audio: 'Chinese',
      status: 'Airing',
      genres: <String>['Drama', 'Fantasy'],
      tags: <String>['Top', 'Popular'],
      episodes: 40,
      offsetDays: -10,
      newRelease: true,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'OpenHouse',
      format: 'Reality',
      kind: '',
      origin: 'United States',
      audio: 'English',
      status: 'Airing',
      genres: <String>['Reality'],
      tags: <String>['Popular'],
      episodes: 20,
      offsetDays: -4,
      newRelease: true,
      rating: 7.4,
    ),
    _SampleProfile(
      key: 'Harbor',
      format: 'Series',
      kind: '',
      origin: 'United States',
      audio: 'English',
      status: 'Airing',
      genres: <String>['Drama', 'Crime'],
      tags: <String>['Top', 'Popular'],
      episodes: 10,
      offsetDays: -9,
      newRelease: true,
      rating: 8.7,
    ),
    _SampleProfile(
      key: 'Lahore',
      format: 'Series',
      kind: '',
      origin: 'Pakistan',
      audio: 'Urdu',
      status: 'Airing',
      genres: <String>['Drama', 'Romance'],
      tags: <String>['Popular'],
      episodes: 30,
      offsetDays: -6,
      newRelease: true,
      rating: 8.0,
    ),
    _SampleProfile(
      key: 'Bosphorus',
      format: 'Series',
      kind: '',
      origin: 'Turkey',
      audio: 'Turkish',
      status: 'Airing',
      genres: <String>['Drama', 'Romance'],
      tags: <String>['Top', 'Popular'],
      episodes: 24,
      offsetDays: -8,
      newRelease: true,
      rating: 8.1,
    ),
    _SampleProfile(
      key: 'Mumbai',
      format: 'Series',
      kind: '',
      origin: 'India',
      audio: 'Hindi',
      status: 'Airing',
      genres: <String>['Drama', 'Family'],
      tags: <String>['Top', 'Popular'],
      episodes: 60,
      offsetDays: -12,
      newRelease: true,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Orbit',
      format: 'Movie',
      kind: '',
      origin: 'United States',
      audio: 'English',
      status: 'Upcoming',
      genres: <String>['Sci-Fi'],
      tags: <String>['Top'],
      episodes: 1,
      offsetDays: 45,
      rating: 8.9,
    ),
    _SampleProfile(
      key: 'Northlight',
      format: 'Series',
      kind: '',
      origin: 'United Kingdom',
      audio: 'English',
      status: 'Upcoming',
      genres: <String>['Mystery'],
      tags: <String>['Popular'],
      episodes: 8,
      offsetDays: 60,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Rue',
      format: 'Movie',
      kind: '',
      origin: 'France',
      audio: 'French',
      status: 'Released',
      genres: <String>['Drama'],
      tags: <String>['Top'],
      episodes: 1,
      offsetDays: -200,
      rating: 8.8,
    ),
  ];
  return _profileTitles(
    profiles,
    _movieAdjectives,
    _movieNouns,
    idPrefix: 'movie',
    contentType: ContentType.movieTv,
  );
}

List<MediaTitle> _profileAnime() {
  const List<_SampleProfile> profiles = <_SampleProfile>[
    _SampleProfile(
      key: 'Reborn',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Adventure'],
      tags: <String>['Isekai', 'Reborn Adventure', 'Shounen'],
      episodes: 12,
      offsetDays: 0,
      newRelease: true,
      rating: 8.8,
    ),
    _SampleProfile(
      key: 'Game',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Action'],
      tags: <String>['Isekai', 'Trapped in a Game', 'Shounen'],
      episodes: 12,
      offsetDays: -1,
      newRelease: true,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Summoned',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Action'],
      tags: <String>['Isekai', 'Summoned Hero', 'Shounen'],
      episodes: 12,
      offsetDays: -3,
      newRelease: true,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Overpowered',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Comedy'],
      tags: <String>['Isekai', 'Overpowered Hero', 'Shounen'],
      episodes: 12,
      offsetDays: -5,
      newRelease: true,
      rating: 8.6,
    ),
    _SampleProfile(
      key: 'Royal',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Romance'],
      tags: <String>['Isekai', 'Royal and Nobility', 'Shounen'],
      episodes: 12,
      offsetDays: -10,
      newRelease: true,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'Chance',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Fantasy', 'Drama'],
      tags: <String>['Isekai', 'One More Chance', 'Shounen'],
      episodes: 12,
      offsetDays: -20,
      newRelease: true,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Donghua',
      format: 'TV',
      kind: 'Donghua (China)',
      origin: 'China',
      audio: 'Chinese',
      status: 'Airing',
      genres: <String>['Action', 'Fantasy'],
      tags: <String>['Shounen'],
      episodes: 12,
      offsetDays: -4,
      newRelease: true,
      rating: 8.1,
    ),
    _SampleProfile(
      key: 'Seoul',
      format: 'TV',
      kind: 'Korean animation',
      origin: 'South Korea',
      audio: 'Korean',
      status: 'Airing',
      genres: <String>['Drama', 'Fantasy'],
      tags: <String>[],
      episodes: 12,
      offsetDays: -8,
      newRelease: true,
      rating: 7.9,
    ),
    _SampleProfile(
      key: 'Western',
      format: 'TV',
      kind: 'Western animation',
      origin: 'United States',
      audio: 'English',
      status: 'Airing',
      genres: <String>['Comedy', 'Adventure'],
      tags: <String>[],
      episodes: 12,
      offsetDays: -12,
      newRelease: true,
      rating: 7.8,
    ),
    _SampleProfile(
      key: 'Nineties',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Mecha', 'Sci-Fi'],
      tags: <String>['Cult Classic'],
      episodes: 26,
      fixedYear: 1995,
      rating: 8.9,
    ),
    _SampleProfile(
      key: 'Millennium',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Action', 'Adventure'],
      tags: <String>['Cult Classic', 'Shounen'],
      episodes: 52,
      fixedYear: 2005,
      rating: 8.7,
    ),
    _SampleProfile(
      key: 'Tens',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Adventure', 'Fantasy'],
      tags: <String>['Shounen'],
      episodes: 24,
      fixedYear: 2015,
      rating: 8.6,
    ),
    _SampleProfile(
      key: 'Gear',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Mecha', 'Action'],
      tags: <String>['Cult Classic'],
      episodes: 24,
      fixedYear: 2018,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Century',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Airing',
      genres: <String>['Adventure', 'Fantasy'],
      tags: <String>['Shounen'],
      episodes: 150,
      offsetDays: -600,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Feature',
      format: 'Movie',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Fantasy', 'Drama'],
      tags: <String>['Top'],
      episodes: 1,
      offsetDays: -60,
      rating: 9.1,
    ),
    _SampleProfile(
      key: 'Archive',
      format: 'OVA',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Finished',
      genres: <String>['Sci-Fi', 'Mecha'],
      tags: <String>['Cult Classic'],
      episodes: 4,
      fixedYear: 2014,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'Soon',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Upcoming',
      genres: <String>['Fantasy'],
      tags: <String>[],
      episodes: 12,
      offsetDays: 30,
      rating: 8.7,
    ),
    _SampleProfile(
      key: 'Next',
      format: 'TV',
      kind: 'Anime (Japan)',
      origin: 'Japan',
      audio: 'Japanese',
      status: 'Upcoming',
      genres: <String>['Sci-Fi'],
      tags: <String>[],
      episodes: 12,
      offsetDays: 200,
      rating: 8.6,
    ),
  ];
  return _profileTitles(
    profiles,
    _animeAdjectives,
    _animeNouns,
    idPrefix: 'anime',
    contentType: ContentType.anime,
  );
}

List<MediaTitle> _profileManga() {
  const List<_SampleProfile> profiles = <_SampleProfile>[
    _SampleProfile(
      key: 'Weekly',
      format: 'Manga',
      kind: 'Manga',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Action', 'Adventure'],
      tags: <String>['Award Winner'],
      episodes: 40,
      colour: 'Black and white',
      demographic: 'Shonen',
      offsetDays: -2,
      rating: 8.7,
    ),
    _SampleProfile(
      key: 'Colour',
      format: 'Manhwa',
      kind: 'Manhwa',
      origin: 'South Korea',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Romance', 'Drama'],
      tags: <String>[],
      episodes: 50,
      colour: 'Full colour',
      demographic: 'Shojo',
      offsetDays: -3,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Scroll',
      format: 'Manhua',
      kind: 'Manhua',
      origin: 'China',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Action', 'Fantasy'],
      tags: <String>[],
      episodes: 60,
      colour: 'Full colour',
      demographic: 'Seinen',
      offsetDays: -4,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'Panel',
      format: 'Webcomic',
      kind: 'Webcomic',
      origin: 'United States',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Comedy', 'Slice of Life'],
      tags: <String>[],
      episodes: 30,
      colour: 'Full colour',
      demographic: 'Josei',
      offsetDays: -5,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Webtoon',
      format: 'Webtoon',
      kind: 'Webtoon',
      origin: 'South Korea',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Drama', 'Romance'],
      tags: <String>[],
      episodes: 45,
      colour: 'Full colour',
      demographic: 'All ages',
      offsetDays: -6,
      rating: 8.1,
    ),
    _SampleProfile(
      key: 'Short',
      format: 'Manga',
      kind: 'Manga',
      origin: 'Japan',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Mystery'],
      tags: <String>['Award Winner'],
      episodes: 25,
      colour: 'Black and white',
      demographic: 'Shonen',
      offsetDays: -300,
      rating: 8.9,
    ),
    _SampleProfile(
      key: 'Shojo',
      format: 'Manga',
      kind: 'Manga',
      origin: 'Japan',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Romance'],
      tags: <String>[],
      episodes: 60,
      colour: 'Black and white',
      demographic: 'Shojo',
      offsetDays: -400,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Epic',
      format: 'Manhua',
      kind: 'Manhua',
      origin: 'China',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Fantasy', 'Action'],
      tags: <String>['Award Winner'],
      episodes: 150,
      colour: 'Full colour',
      demographic: 'Seinen',
      offsetDays: -500,
      rating: 8.8,
    ),
    _SampleProfile(
      key: 'Josei',
      format: 'Manga',
      kind: 'Manga',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Slice of Life'],
      tags: <String>[],
      episodes: 35,
      colour: 'Black and white',
      demographic: 'Josei',
      offsetDays: -20,
      rating: 8.0,
    ),
    _SampleProfile(
      key: 'OneShot',
      format: 'One-shot',
      kind: 'Manga',
      origin: 'Japan',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Drama'],
      tags: <String>[],
      episodes: 1,
      colour: 'Full colour',
      demographic: 'Shonen',
      offsetDays: -3,
      rating: 8.6,
    ),
    _SampleProfile(
      key: 'Soon',
      format: 'Manhwa',
      kind: 'Manhwa',
      origin: 'South Korea',
      audio: 'None',
      status: 'Upcoming',
      genres: <String>['Fantasy'],
      tags: <String>[],
      episodes: 40,
      colour: 'Full colour',
      demographic: 'Shonen',
      offsetDays: 60,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Next',
      format: 'Manhua',
      kind: 'Manhua',
      origin: 'China',
      audio: 'None',
      status: 'Upcoming',
      genres: <String>['Action'],
      tags: <String>[],
      episodes: 40,
      colour: 'Full colour',
      demographic: 'Seinen',
      offsetDays: 200,
      rating: 8.1,
    ),
  ];
  return _profileTitles(
    profiles,
    _mangaAdjectives,
    _mangaNouns,
    idPrefix: 'manga',
    contentType: ContentType.manga,
  );
}

List<MediaTitle> _profileNovels() {
  const List<_SampleProfile> profiles = <_SampleProfile>[
    _SampleProfile(
      key: 'Light',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>[],
      episodes: 40,
      offsetDays: -2,
      rating: 8.9,
    ),
    _SampleProfile(
      key: 'Web',
      format: 'Web novel',
      kind: 'Web novel',
      origin: 'United States',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Romance'],
      tags: <String>[],
      episodes: 60,
      offsetDays: -20,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'Jianghu',
      format: 'Chinese web novel',
      kind: 'Chinese web novel',
      origin: 'China',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Action'],
      tags: <String>[],
      episodes: 80,
      offsetDays: -5,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Hangul',
      format: 'Korean novel',
      kind: 'Korean novel',
      origin: 'South Korea',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Slice of Life'],
      tags: <String>[],
      episodes: 35,
      offsetDays: -10,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Fantasy',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>[],
      episodes: 30,
      offsetDays: -40,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Romance',
      format: 'Web novel',
      kind: 'Web novel',
      origin: 'United States',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Romance'],
      tags: <String>[],
      episodes: 50,
      offsetDays: -60,
      rating: 8.1,
    ),
    _SampleProfile(
      key: 'Action',
      format: 'Chinese web novel',
      kind: 'Chinese web novel',
      origin: 'China',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Action'],
      tags: <String>[],
      episodes: 90,
      offsetDays: -70,
      rating: 8.3,
    ),
    _SampleProfile(
      key: 'Slice',
      format: 'Korean novel',
      kind: 'Korean novel',
      origin: 'South Korea',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Slice of Life'],
      tags: <String>[],
      episodes: 45,
      offsetDays: -80,
      rating: 8.0,
    ),
    _SampleProfile(
      key: 'Reborn',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>['Reborn'],
      episodes: 55,
      offsetDays: -3,
      rating: 8.6,
    ),
    _SampleProfile(
      key: 'Transmigrated',
      format: 'Chinese web novel',
      kind: 'Chinese web novel',
      origin: 'China',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>['Transmigrated'],
      episodes: 100,
      offsetDays: -6,
      rating: 8.4,
    ),
    _SampleProfile(
      key: 'Game',
      format: 'Korean novel',
      kind: 'Korean novel',
      origin: 'South Korea',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Action'],
      tags: <String>['Trapped in a Game'],
      episodes: 70,
      offsetDays: -9,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Summoned',
      format: 'Web novel',
      kind: 'Web novel',
      origin: 'United States',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>['Summoned Hero'],
      episodes: 65,
      offsetDays: -12,
      rating: 8.1,
    ),
    _SampleProfile(
      key: 'Novella',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Drama'],
      tags: <String>['Award Winner'],
      episodes: 25,
      offsetDays: -300,
      rating: 8.8,
    ),
    _SampleProfile(
      key: 'Saga',
      format: 'Chinese web novel',
      kind: 'Chinese web novel',
      origin: 'China',
      audio: 'None',
      status: 'Completed',
      genres: <String>['Fantasy'],
      tags: <String>['Award Winner'],
      episodes: 180,
      offsetDays: -500,
      rating: 9.0,
    ),
    _SampleProfile(
      key: 'Soon',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Upcoming',
      genres: <String>['Fantasy'],
      tags: <String>[],
      episodes: 40,
      offsetDays: 60,
      rating: 8.5,
    ),
    _SampleProfile(
      key: 'Next',
      format: 'Korean novel',
      kind: 'Korean novel',
      origin: 'South Korea',
      audio: 'None',
      status: 'Upcoming',
      genres: <String>['Romance'],
      tags: <String>[],
      episodes: 40,
      offsetDays: 200,
      rating: 8.2,
    ),
    _SampleProfile(
      key: 'Top',
      format: 'Light novel',
      kind: 'Light novel',
      origin: 'Japan',
      audio: 'None',
      status: 'Ongoing',
      genres: <String>['Fantasy'],
      tags: <String>['Top'],
      episodes: 50,
      offsetDays: -100,
      rating: 9.3,
    ),
  ];
  return _profileTitles(
    profiles,
    _novelAdjectives,
    _novelNouns,
    idPrefix: 'novel',
    contentType: ContentType.novel,
  );
}
