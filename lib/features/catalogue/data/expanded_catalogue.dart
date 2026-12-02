import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'provider_seed.dart';

/// Batch A2 CR-38: deterministic, original expansion of the local catalogue.
///
/// Every entry is fictional. The data deliberately covers each CR-39 facet
/// (kind, format, origin, colour, demographic, status, audio, year and genre)
/// so no filter can render an empty value. No network, provider, source or
/// third-party metadata is involved.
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
  return titles;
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
  return titles;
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
  return titles;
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
  return titles;
}
