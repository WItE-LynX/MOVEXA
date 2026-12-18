import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/detail/season_mapping.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_season.dart';

AniListMedia _media(int id, String? english, String? romaji) {
  return AniListMedia(
    id: id,
    title: AniListTitleNames(english: english, romaji: romaji),
  );
}

AniListRelation _relation(String type, AniListMedia media) {
  return AniListRelation(relationType: type, media: media);
}

ExtensionEpisode _episode(int? season, int? number, String name) {
  return ExtensionEpisode(
    name: name,
    data: 'data-$name',
    season: season,
    episode: number,
  );
}

ExtensionMedia _pack(String name, List<ExtensionEpisode> episodes) {
  return ExtensionMedia(
    name: name,
    url: 'https://example.test/$name',
    apiName: 'MovieBox',
    episodes: episodes,
  );
}

void main() {
  group('seasonNumberFromTitles', () {
    test('reads a trailing roman numeral', () {
      expect(seasonNumberFromTitles(<String?>['Mob Psycho 100 III']), 3);
      expect(seasonNumberFromTitles(<String?>['Mob Psycho 100 II']), 2);
      expect(
        seasonNumberFromTitles(<String?>['Mob Psycho 100 IV']),
        4,
      );
    });

    test('reads word and ordinal season markers', () {
      expect(seasonNumberFromTitles(<String?>['My Hero Academia Season 4']), 4);
      expect(seasonNumberFromTitles(<String?>['Overlord 2nd Season']), 2);
      expect(seasonNumberFromTitles(<String?>['Attack on Titan 3rd Season']), 3);
    });

    test('a plain title has no season marker', () {
      expect(seasonNumberFromTitles(<String?>['Mob Psycho 100']), isNull);
      expect(seasonNumberFromTitles(<String?>['Fate/Zero']), isNull);
      expect(seasonNumberFromTitles(<String?>['Cowboy Bebop']), isNull);
    });
  });

  group('anilistSeasonNumber', () {
    test('uses the title marker first', () {
      expect(
        anilistSeasonNumber(
          title: const AniListTitleNames(english: 'Mob Psycho 100 III'),
        ),
        3,
      );
    });

    test('a marked prequel makes the current entry the next season', () {
      expect(
        anilistSeasonNumber(
          title: const AniListTitleNames(english: 'Mob Psycho 100 III'),
          relations: <AniListRelation>[
            _relation('PREQUEL', _media(2, 'Mob Psycho 100 II', null)),
          ],
        ),
        3,
      );
      // The season-2 page itself has the season-3 page as its sequel.
      expect(
        anilistSeasonNumber(
          title: const AniListTitleNames(english: 'Mob Psycho 100 II'),
          relations: <AniListRelation>[
            _relation('SEQUEL', _media(3, 'Mob Psycho 100 III', null)),
          ],
        ),
        2,
      );
    });

    test('a sequel gives a season 1 offset to an unmarked title', () {
      expect(
        anilistSeasonNumber(
          title: const AniListTitleNames(english: 'Mob Psycho 100'),
          relations: <AniListRelation>[
            _relation('SEQUEL', _media(2, 'Mob Psycho 100 II', null)),
          ],
        ),
        1,
      );
    });

    test('no marker and no marked relation stays unknown', () {
      expect(
        anilistSeasonNumber(
          title: const AniListTitleNames(english: 'Cowboy Bebop'),
          relations: <AniListRelation>[
            _relation('SIDE_STORY', _media(9, 'Cowboy Bebop: Ein', null)),
          ],
        ),
        isNull,
      );
    });
  });

  group('seasonEpisodes', () {
    test('returns only the requested tagged season', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100 [Hindi] S1-S3',
        <ExtensionEpisode>[
          _episode(1, 1, 'S1E1'),
          _episode(1, 2, 'S1E2'),
          _episode(2, 1, 'S2E1'),
          _episode(2, 2, 'S2E2'),
          _episode(3, 1, 'S3E1'),
          _episode(3, 2, 'S3E2'),
        ],
      );
      expect(
        seasonEpisodes(pack, 3)?.map((ExtensionEpisode e) => e.name),
        <String>['S3E1', 'S3E2'],
      );
    });

    test('a tagged pack without that season is empty, not null', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100 [Hindi]',
        <ExtensionEpisode>[_episode(1, 1, 'S1E1')],
      );
      expect(seasonEpisodes(pack, 3), isEmpty);
    });

    test('season-0 specials do not hide untagged regular seasons', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100 [Hindi] S1-S3',
        <ExtensionEpisode>[
          _episode(0, 1, 'Special'),
          _episode(null, 1, 'S1E1'),
          _episode(null, 2, 'S1E2'),
          _episode(null, 1, 'S2E1'),
          _episode(null, 2, 'S2E2'),
          _episode(null, 1, 'S3E1'),
        ],
      );
      expect(seasonEpisodes(pack, 1)?.length, 2);
      expect(seasonEpisodes(pack, 3)?.single.name, 'S3E1');
    });

    test('untagged multi-season packs split on the episode-number reset', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100 [Hindi] S1-S3',
        <ExtensionEpisode>[
          _episode(null, 1, 'S1E1'),
          _episode(null, 2, 'S1E2'),
          _episode(null, 1, 'S2E1'),
          _episode(null, 2, 'S2E2'),
          _episode(null, 1, 'S3E1'),
        ],
      );
      expect(seasonEpisodes(pack, 1)?.length, 2);
      expect(
        seasonEpisodes(pack, 3)?.single.name,
        'S3E1',
      );
    });

    test('an untagged single-season pack keeps the full list', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100',
        <ExtensionEpisode>[
          _episode(null, 1, 'E1'),
          _episode(null, 2, 'E2'),
        ],
      );
      expect(seasonEpisodes(pack, 1), isNull);
    });

    test('null season always keeps the full list', () {
      final ExtensionMedia pack = _pack(
        'Mob Psycho 100 [Hindi] S1-S3',
        <ExtensionEpisode>[
          _episode(1, 1, 'S1E1'),
          _episode(3, 1, 'S3E1'),
        ],
      );
      expect(seasonEpisodes(pack, null), isNull);
    });
  });

  group('season-aware source matching', () {
    test('a combined pack proves the roman-numeral season page', () {
      expect(
        sourceResultMatchesTruth(
          name: 'Mob Psycho 100 [Hindi] S1-S3',
          titleKeys: const <String>{'mobpsycho100iii'},
          year: 2022,
          season: 3,
        ),
        isTrue,
      );
      expect(
        sourceResultMatchesTruth(
          name: 'Mob Psycho 100 [Hindi] S1-S3',
          titleKeys: const <String>{'mobpsycho100ii'},
          year: 2019,
          season: 2,
        ),
        isTrue,
      );
    });

    test('a pack that stops before the requested season does not match', () {
      expect(
        sourceResultMatchesTruth(
          name: 'Mob Psycho 100 [Hindi] S1-S2',
          titleKeys: const <String>{'mobpsycho100iii'},
          season: 3,
        ),
        isFalse,
      );
    });

    test('a base title without a season range does not match', () {
      expect(
        sourceResultMatchesTruth(
          name: 'Mob Psycho 100 [Hindi]',
          titleKeys: const <String>{'mobpsycho100iii'},
          season: 3,
        ),
        isFalse,
      );
    });

    test('the base spelling is searched for a sequel page', () {
      const SourceResolveRequest request = SourceResolveRequest(
        title: 'Mob Psycho 100 III',
        kind: SourceKind.streaming,
        year: 2022,
      );
      expect(request.seasonNumber, 3);
      expect(request.queries, contains('Mob Psycho 100'));
    });

    test('baseTitleWithoutSeason leaves plain titles alone', () {
      expect(baseTitleWithoutSeason('Mob Psycho 100'), 'Mob Psycho 100');
      expect(baseTitleWithoutSeason('Mob Psycho 100 III'), 'Mob Psycho 100');
      expect(
        baseTitleWithoutSeason('My Hero Academia Season 4'),
        'My Hero Academia',
      );
    });
  });

  group('franchiseSeasonChain', () {
    AniListMedia anime(
      int id,
      String title, {
      String type = 'ANIME',
      String? format = 'TV',
      int? year,
    }) {
      return AniListMedia(
        id: id,
        title: AniListTitleNames(english: title, romaji: title),
        type: type,
        format: format,
        seasonYear: year,
      );
    }

    test('direct neighbours keep same-type series prequels and sequels only',
        () {
      final AniListMedia naruto = anime(20, 'Naruto', year: 2002);
      final AniListRelation shippuden = _relation(
        'SEQUEL',
        anime(1735, 'Naruto: Shippuden', year: 2007),
      );
      final List<AniListRelation> relations = <AniListRelation>[
        shippuden,
        _relation('SIDE_STORY', anime(500, 'Road to Ninja', format: 'MOVIE')),
        _relation('ALTERNATIVE', anime(501, 'OVA', format: 'OVA')),
        _relation(
          'SOURCE',
          anime(600, 'Naruto', type: 'MANGA', format: 'MANGA'),
        ),
      ];
      expect(
        franchiseSeasonNeighbours(naruto, relations)
            .map((AniListMedia media) => media.id),
        <int>[1735],
      );
    });

    test('known relations connect a sequel of a sequel in order', () {
      final AniListMedia naruto = anime(20, 'Naruto', year: 2002);
      final AniListMedia shippuden =
          anime(1735, 'Naruto: Shippuden', year: 2007);
      final AniListMedia boruto =
          anime(97938, 'Boruto: Naruto Next Generations', year: 2017);
      final List<AniListRelation> narutoRelations = <AniListRelation>[
        _relation('SEQUEL', shippuden),
      ];
      // Without Shippuden's own relations only the direct sequel is known.
      expect(
        franchiseSeasonChain(current: naruto, relations: narutoRelations)
            .map((AniListMedia media) => media.id),
        <int>[20, 1735],
      );
      // Once Shippuden's bundle has loaded, Boruto joins after it.
      expect(
        franchiseSeasonChain(
          current: naruto,
          relations: narutoRelations,
          known: <int, List<AniListRelation>>{
            1735: <AniListRelation>[
              _relation('PREQUEL', naruto),
              _relation(
                'SEQUEL',
                anime(21579, 'Boruto: The Movie', format: 'SPECIAL', year: 2015),
              ),
              _relation('SEQUEL', boruto),
            ],
          },
        ).map((AniListMedia media) => media.id),
        <int>[20, 1735, 97938],
      );
    });
  });
}
