import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_capabilities.dart';
import 'package:movexa/features/sources/source_language_detector.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';

import 'test_harness.dart';

const RemoteRepoDraft _draft = RemoteRepoDraft(
  name: 'Language repo',
  author: 'Test',
  sources: <RemoteSourceDraft>[
    RemoteSourceDraft(
      name: 'Source A',
      language: 'en',
      version: '1.0',
      pluginUrl: 'https://example.com/a.cs3',
    ),
    RemoteSourceDraft(
      name: 'Source B',
      language: 'en',
      version: '1.0',
      pluginUrl: 'https://example.com/b.cs3',
    ),
  ],
);

Future<SourceLibrary> _library({String language = 'Hindi'}) async {
  final SourceLibrary library = SourceLibrary(await testSettings());
  final SourceRepo repo = library.addRemoteRepo(
    'mangayomi',
    url: 'https://example.com/index.json',
    kind: SourceKind.streaming,
    draft: _draft,
  );
  for (final SourceEntry source in repo.sources) {
    library.setSourceInstalled(source, true);
    library.recordExtensionInstall(
      source,
      provider: 'Provider-${source.id}',
      path: '/tmp/${source.id}.cs3',
    );
  }
  library.setPriority(repo.sources);
  library.settings.setContentLanguage(language);
  return library;
}

MediaTitle _title({String id = 'source-movie-9001'}) {
  return MediaTitle(
    id: id,
    title: 'Source Verified',
    tagline: '2026 · Movie',
    synopsis: '',
    type: 'Movie',
    year: 2026,
    rating: 8.1,
    genres: const <String>['Drama'],
    artIndex: 1,
    originalLanguage: 'English',
    releaseDate: '2026-01-10',
  );
}

ExtensionMedia _media({String? dub = 'Hindi Dub'}) {
  return ExtensionMedia(
    name: 'Source Verified',
    url: 'https://example.com/title',
    apiName: 'Provider',
    episodes: <ExtensionEpisode>[
      ExtensionEpisode(name: 'Episode 1', data: 'episode-1', dub: dub),
    ],
  );
}

void main() {
  test('a source episode label becomes the chosen HINDI badge', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title();
    int searches = 0;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: title.title,
            url: 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: 'Hindi Dub');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[
            ExtensionLink(
              url: 'https://example.com/video.mp4',
              name: '1080p Hindi',
              isM3u8: false,
            ),
          ],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    expect(searches, greaterThan(0));
    expect(store.audioForTitle(title.id), contains('hindi'));
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'HINDI',
    );
    expect(searches, 1);
  });

  test('link names alone can verify the chosen language', () async {
    final SourceLibrary library = await _library(language: 'Tamil');
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-tv-7001');

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: title.title,
            url: 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[
            ExtensionLink(
              url: 'https://example.com/video.mp4',
              name: 'Tamil Original Audio',
              isM3u8: false,
            ),
          ],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    expect(store.audioForTitle(title.id), contains('tamil'));
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Tamil',
        observedAudio: store.audioForTitle(title.id),
      ),
      'TAMIL',
    );
  });

  test('a source with only English audio never invents a HINDI badge',
      () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9002');
    int searches = 0;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: title.title,
            url: 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: 'English');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[
            ExtensionLink(
              url: 'https://example.com/video.mp4',
              name: '1080p English',
              isM3u8: false,
            ),
          ],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    // Both installed sources were swept; stopping at the first miss would
    // hide a Hindi track offered by the second source.
    expect(searches, 2);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'DUB',
    );
  });

  test('the cooldown stops repeated source sweeps for the same poster',
      () async {
    final SourceLibrary library = await _library();
    final MediaTitle title = _title(id: 'source-movie-9003');
    int searches = 0;
    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: title.title,
            url: 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: 'Hindi Dub');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);
    final int first = searches;
    expect(first, greaterThan(0));

    await detector.scan(title, ContentType.movieTv);
    expect(searches, first);
  });

  test('a Hindi miss does not block a later Tamil sweep', () async {
    final SourceLibrary library = await _library();
    final MediaTitle title = _title(id: 'source-tv-7002');
    int searches = 0;
    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      maxLinkProbesPerTitle: 0,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: title.title,
            url: 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: 'English');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv, language: 'Hindi');
    final int hindiSearches = searches;
    expect(hindiSearches, greaterThan(0));

    await detector.scan(title, ContentType.movieTv, language: 'Tamil');
    expect(searches, greaterThan(hindiSearches));
  });

  test('bracketed audio tags compare equal to the plain title', () {
    expect(
      normalizedTitleKey('Clayface [Hindi]'),
      normalizedTitleKey('Clayface'),
    );
    expect(
      normalizedTitleKey('Demon Slayer: Kimetsu no Yaiba [Hindi] S1-S5'),
      normalizedTitleKey('Demon Slayer: Kimetsu no Yaiba'),
    );
    expect(
      normalizedTitleKey('Some Show (Tamil Dub)'),
      normalizedTitleKey('Some Show'),
    );
    // A language word that is part of the real title is not a tag.
    expect(
      normalizedTitleKey('Hindi Medium'),
      isNot(normalizedTitleKey('Medium')),
    );
  });

  test('a MovieBox-style [Hindi] result alone proves the badge', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9101');
    int linkCalls = 0;
    int mediaCalls = 0;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Source Verified [Hindi]',
            url: 'https://example.com/title-hindi',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        mediaCalls++;
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        linkCalls++;
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    // The tag is source evidence; neither the detail load nor the link probe
    // is needed for a tag-only proof.
    expect(mediaCalls, 0);
    expect(linkCalls, 0);
    expect(store.audioForTitle(title.id), contains('hindi'));
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'HINDI',
    );
  });

  test('anime falls back to a language-tagged search', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = MediaTitle(
      id: 'source-tv-9102',
      title: 'Demon Slayer: Kimetsu no Yaiba',
      tagline: '2026 · TV',
      synopsis: '',
      type: 'TV',
      year: 2026,
      rating: 8.6,
      genres: const <String>['Animation'],
      artIndex: 1,
      originalLanguage: 'Japanese',
      releaseDate: '2026-01-10',
    );
    final List<String> queries = <String>[];

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        queries.add(query);
        if (query.toLowerCase().contains('hindi')) {
          return <ExtensionSearchResult>[
            ExtensionSearchResult(
              name: 'Demon Slayer: Kimetsu no Yaiba [Hindi] S1-S5',
              url: 'https://example.com/demon-hindi',
              apiName: provider,
            ),
          ];
        }
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Demon Slayer the Movie: Mugen Train',
            url: 'https://example.com/demon-movie',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.anime);

    expect(
      queries.any((String query) => query.toLowerCase().contains('hindi')),
      isTrue,
    );
    expect(store.audioForTitle(title.id), contains('hindi'));
    expect(
      posterLanguageBadge(
        title,
        ContentType.anime,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'HINDI',
    );
  });

  test('a romaji alias finds the MovieBox Hindi dub', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = MediaTitle(
      id: 'anilist-9103',
      title: 'Attack on Titan',
      alternativeTitles: const <String>['Shingeki no Kyojin'],
      tagline: '2013 · TV',
      synopsis: '',
      type: 'TV',
      year: 2013,
      rating: 8.6,
      genres: const <String>['Animation'],
      artIndex: 1,
      originalLanguage: 'Japanese',
      releaseDate: '2013-04-07',
    );
    final List<String> queries = <String>[];

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        queries.add(query);
        // MovieBox indexes the anime by its romaji name, not the English
        // title AniList displays. The detector must search aliases.
        if (query.toLowerCase().contains('shingeki')) {
          return <ExtensionSearchResult>[
            ExtensionSearchResult(
              name: 'Shingeki no Kyojin [Hindi]',
              url: 'https://example.com/aot-hindi',
              apiName: provider,
            ),
          ];
        }
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.anime);

    expect(queries, contains('Shingeki no Kyojin'));
    expect(store.audioForTitle(title.id), contains('hindi'));
    expect(
      posterLanguageBadge(
        title,
        ContentType.anime,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'HINDI',
    );
  });

  test('an AniList synonym cannot prove a different work', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = MediaTitle(
      id: 'anilist-155017',
      title: 'Petit Clover Advance',
      searchAliases: const <String>['Black Clover'],
      tagline: '2023 · TV',
      synopsis: '',
      type: 'TV',
      year: 2023,
      rating: 8,
      genres: const <String>['Comedy'],
      artIndex: 1,
      originalLanguage: 'Japanese',
      releaseDate: '2023-10-02',
    );
    final List<String> queries = <String>[];

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        queries.add(query);
        // AniList lists "Black Clover" as a synonym of Petit Clover Advance,
        // but that row belongs to a different work.
        if (query.toLowerCase().contains('black clover')) {
          return <ExtensionSearchResult>[
            ExtensionSearchResult(
              name: 'Black Clover [Hindi]',
              url: 'https://example.com/black-clover-hindi',
              apiName: provider,
            ),
          ];
        }
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.anime);

    expect(queries, contains('Black Clover'));
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    expect(
      posterLanguageBadge(
        title,
        ContentType.anime,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      isNot('HINDI'),
    );
  });

  test('enabling a source after a miss rechecks the poster immediately',
      () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9201');
    final SourceEntry second = library.resolveSources.firstWhere(
        (SourceEntry source) =>
            source.name == 'Source B' && source.kind == SourceKind.streaming);
    library.setSourceEnabled(second, false);
    final String secondProvider = 'Provider-${second.id}';
    final List<String> searches = <String>[];

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches.add(provider);
        if (provider == secondProvider) {
          return <ExtensionSearchResult>[
            ExtensionSearchResult(
              name: 'Source Verified [Hindi]',
              url: 'https://example.com/source-verified-hindi',
              apiName: provider,
            ),
          ];
        }
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    final int missSearches = searches.length;
    expect(searches, isNot(contains(secondProvider)));

    // Installing or enabling MovieBox must not wait for the miss cooldown.
    library.setSourceEnabled(second, true);
    await detector.scan(title, ContentType.movieTv);

    expect(searches.length, greaterThan(missSearches));
    expect(searches, contains(secondProvider));
    expect(store.audioForTitle(title.id), contains('hindi'));
  });

  test('a movie is never proven by an S1-S5 tagged result', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9301');
    int mediaCalls = 0;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Source Verified [Hindi] S1-S5',
            url: 'https://example.com/title-seasons',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        mediaCalls++;
        return _media(dub: 'Hindi Dub');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    // A season range cannot describe a movie, so the result is rejected
    // before a detail load could invent a HINDI badge.
    expect(mediaCalls, 0);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      isNot('HINDI'),
    );
  });

  test('a result with a different year is rejected', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9302');
    int mediaCalls = 0;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Source Verified (2019) [Hindi]',
            url: 'https://example.com/title-2019',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        mediaCalls++;
        return _media(dub: 'Hindi Dub');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);

    // The metadata title is 2026; the 2019 remake must not inherit its badge.
    expect(mediaCalls, 0);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
  });

  test('a failed search is not cached as a language miss', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9303');
    int searches = 0;
    bool offline = true;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        if (offline) throw StateError('source offline');
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Source Verified [Hindi]',
            url: 'https://example.com/title-late',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    final int afterFailure = searches;
    expect(afterFailure, greaterThan(0));

    // A source error is not a miss: the next poster build must retry instead
    // of waiting for the 30-minute cooldown.
    offline = false;
    await detector.scan(title, ContentType.movieTv);
    expect(searches, greaterThan(afterFailure));
    expect(store.audioForTitle(title.id), contains('hindi'));
  });

  test('a timed-out detail load is not cached as a language miss', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = _title(id: 'source-movie-9304');
    int searches = 0;
    bool slow = true;

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      sourceTimeout: const Duration(milliseconds: 20),
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: slow ? 'Source Verified' : 'Source Verified [Hindi]',
            url: 'https://example.com/title-slow',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return _media(dub: null);
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.movieTv);
    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    final int afterTimeout = searches;
    expect(afterTimeout, greaterThan(0));

    slow = false;
    await detector.scan(title, ContentType.movieTv);
    expect(searches, greaterThan(afterTimeout));
    expect(store.audioForTitle(title.id), contains('hindi'));
  });

  test('Steins;Gate stays DUB without real Hindi evidence', () async {
    final SourceLibrary library = await _library();
    final SourceCapabilityStore store = library.capabilities;
    final MediaTitle title = MediaTitle(
      id: 'source-tv-9305',
      title: 'Steins;Gate',
      tagline: '2011 · TV',
      synopsis: '',
      type: 'TV',
      year: 2011,
      rating: 9.1,
      genres: const <String>['Sci-Fi'],
      artIndex: 1,
      originalLanguage: 'Japanese',
      releaseDate: '2011-04-06',
    );

    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Steins;Gate (Tamil Dub)',
            url: 'https://example.com/steins-tamil',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return _media(dub: 'English');
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(title, ContentType.anime);

    expect(store.audioForTitle(title.id), isNot(contains('hindi')));
    expect(
      posterLanguageBadge(
        title,
        ContentType.anime,
        'Hindi',
        observedAudio: store.audioForTitle(title.id),
      ),
      'DUB',
    );
  });

  test('visible posters bypass the background session cap', () async {
    final SourceLibrary library = await _library();
    int searches = 0;
    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      maxTitlesPerSession: 1,
      maxConcurrent: 1,
      search: ({
        required String provider,
        required String query,
      }) async {
        searches++;
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return null;
      },
      linksLoader: ({
        required String provider,
        required String data,
      }) async {
        return const ExtensionLinks(
          links: <ExtensionLink>[],
          subtitles: <ExtensionSubtitle>[],
        );
      },
    );

    await detector.scan(_title(id: 'source-movie-9402'), ContentType.movieTv);
    final int afterFirst = searches;
    expect(afterFirst, greaterThan(0));

    // The session budget is spent; a background scan waits for the next build.
    await detector.scan(
      _title(id: 'source-movie-9403'),
      ContentType.movieTv,
      visible: false,
    );
    expect(searches, afterFirst);

    // The same poster, now visible, must still be served immediately.
    await detector.scan(_title(id: 'source-movie-9403'), ContentType.movieTv);
    expect(searches, greaterThan(afterFirst));
  });
}
