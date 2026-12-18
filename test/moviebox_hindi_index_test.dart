import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/core/ui/poster_badges.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_language_index.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';

import 'test_harness.dart';

const RemoteRepoDraft _draft = RemoteRepoDraft(
  name: 'MovieBox repo',
  author: 'Test',
  sources: <RemoteSourceDraft>[
    RemoteSourceDraft(
      name: 'MovieBox',
      language: 'en',
      version: '1.0',
      pluginUrl: 'https://example.com/moviebox.cs3',
    ),
  ],
);

Future<SourceLibrary> _library() async {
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
      provider: 'MovieBox',
      path: '/tmp/moviebox.cs3',
    );
  }
  library.setPriority(repo.sources);
  return library;
}

MediaTitle _title(
  String name, {
  int year = 2019,
  String type = 'TV',
  List<String> alternativeTitles = const <String>[],
  List<String> searchAliases = const <String>[],
}) {
  return MediaTitle(
    id: 'tmdb-$name',
    title: name,
    tagline: '',
    synopsis: '',
    type: type,
    year: year,
    rating: 8,
    genres: const <String>['Animation'],
    artIndex: 1,
    originalLanguage: 'Japanese',
    alternativeTitles: alternativeTitles,
    searchAliases: searchAliases,
  );
}

const ExtensionHomeList _animeHindiRows = ExtensionHomeList(
  name: 'Anime — Hindi dub',
  items: <ExtensionSearchResult>[
    ExtensionSearchResult(
      name: 'Demon Slayer',
      url: 'https://moviebox.example/demon-slayer',
      apiName: 'MovieBox',
      type: 'TvSeries',
    ),
    ExtensionSearchResult(
      name: 'Jujutsu Kaisen (2020)',
      url: 'https://moviebox.example/jujutsu',
      apiName: 'MovieBox',
      type: 'TvSeries',
    ),
    ExtensionSearchResult(
      name: 'Naruto Shippuden the Movie',
      url: 'https://moviebox.example/naruto-movie',
      apiName: 'MovieBox',
      type: 'Movie',
    ),
    ExtensionSearchResult(
      name: 'One Piece S1-S5',
      url: 'https://moviebox.example/one-piece',
      apiName: 'MovieBox',
      type: 'TvSeries',
    ),
    ExtensionSearchResult(
      name: 'Vikram [Tamil]',
      url: 'https://moviebox.example/vikram',
      apiName: 'MovieBox',
      type: 'Movie',
    ),
    ExtensionSearchResult(
      name: 'Unrelated Show',
      url: 'https://moviebox.example/unrelated',
      apiName: 'MovieBox',
      type: 'TvSeries',
    ),
  ],
);

Future<ExtensionHomePage?> _fakeHome({
  required String provider,
  required String data,
  required int page,
  bool silent = true,
}) async {
  if (data != '1|1006;classify=Hindi dub' || page != 1) {
    return const ExtensionHomePage();
  }
  return const ExtensionHomePage(lists: <ExtensionHomeList>[_animeHindiRows]);
}

Future<MovieBoxHindiIndex> _harvestedIndex() async {
  final SourceLibrary library = await _library();
  final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
    library: library,
    homePage: _fakeHome,
    extensionLoader: (String path) async => const <ExtensionProvider>[],
  );
  expect(await harvester.refresh(), 6);
  return harvester;
}

void main() {
  test('MovieBox Hindi feed records real catalogue audio', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    final SourceLanguageIndex index = harvester.index;

    expect(
      index.languagesFor(_title('Demon Slayer'), ContentType.anime),
      contains('hindi'),
    );
    expect(
      index.languagesFor(
        _title('Demon Slayer', alternativeTitles: <String>['Kimetsu no Yaiba']),
        ContentType.anime,
      ),
      contains('hindi'),
    );
    expect(
      index.languagesFor(
          _title('Jujutsu Kaisen', year: 2020), ContentType.anime),
      contains('hindi'),
    );
  });

  test('year guard rejects a remake with the same name', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(
      harvester.index.languagesFor(
        _title('Jujutsu Kaisen', year: 2017),
        ContentType.anime,
      ),
      isEmpty,
    );
  });

  test('movie and series rows never cross-prove each other', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    final SourceLanguageIndex index = harvester.index;

    expect(
      index.languagesFor(
        _title('Naruto Shippuden the Movie', type: 'Movie'),
        ContentType.anime,
      ),
      contains('hindi'),
    );
    expect(
      index.languagesFor(
        _title('Naruto Shippuden the Movie', type: 'TV'),
        ContentType.anime,
      ),
      isEmpty,
    );
    expect(
      index.languagesFor(
        _title('Demon Slayer', type: 'Movie'),
        ContentType.anime,
      ),
      isEmpty,
    );
  });

  test('season rows cannot prove a movie', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    final SourceLanguageIndex index = harvester.index;

    expect(
      index.languagesFor(_title('One Piece'), ContentType.anime),
      contains('hindi'),
    );
    expect(
      index.languagesFor(_title('One Piece', type: 'Movie'), ContentType.anime),
      isEmpty,
    );
  });

  test('unrelated catalog titles stay unproven', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(
      harvester.index.languagesFor(
        _title('Demon Slayer: Mugen Train'),
        ContentType.anime,
      ),
      isEmpty,
    );
    expect(
      harvester.index.languagesFor(
        _title('Unrelated Show Two'),
        ContentType.anime,
      ),
      isEmpty,
    );
  });

  test('explicit language tags add evidence but never remove Hindi', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(
      harvester.index.languagesFor(
        _title('Vikram', type: 'Movie'),
        ContentType.anime,
      ),
      containsAll(<String>['hindi', 'tamil']),
    );
  });

  test('index evidence paints HINDI without renaming the title', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    final MediaTitle title = _title('Demon Slayer');
    final Set<String> observed = harvester.index.languagesFor(
      title,
      ContentType.anime,
    );
    expect(
      posterLanguageBadge(
        title,
        ContentType.anime,
        'Hindi',
        observedAudio: observed,
      ),
      'HINDI',
    );
    expect(
        titleWithLanguage(title, ContentType.anime, 'Hindi'), 'Demon Slayer');
  });

  test('reading types never read the audio index', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(
      harvester.index.languagesFor(
        _title('Demon Slayer', type: 'Manga'),
        ContentType.manga,
      ),
      isEmpty,
    );
    expect(
      posterLanguageBadge(
        _title('Demon Slayer', type: 'Manga'),
        ContentType.manga,
        'Hindi',
        observedAudio: harvester.index.languagesFor(
          _title('Demon Slayer', type: 'Blank'),
          ContentType.anime,
        ),
      ),
      isNull,
    );
  });

  test('a second harvest merges without duplicating records', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(await harvester.refresh(), 6);
    final Set<String> languages = harvester.index.languagesFor(
      _title('Demon Slayer'),
      ContentType.anime,
    );
    expect(languages, contains('hindi'));
    expect(languages.length, 1);
  });

  testWidgets('search-row badge reads harvested index without scanning',
      (WidgetTester tester) async {
    final settings = await testSettings();
    SourceLanguageIndex(settings).recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Demon Slayer',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
      ),
    ]);
    final MediaTitle title = _title('Demon Slayer');
    await tester.pumpWidget(
      testApp(
        PosterLanguageBadge(
          mediaTitle: title,
          type: ContentType.anime,
          chosenLanguage: 'Hindi',
          compact: true,
          autoScan: false,
        ),
        settings,
      ),
    );
    await tester.pump();
    expect(find.text('HINDI'), findsOneWidget);
    expect(find.text('Demon Slayer'), findsNothing);
  });

  test('empty catalogue pages stop the harvest', () async {
    final SourceLibrary library = await _library();
    int calls = 0;
    final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        return const ExtensionHomePage();
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );
    expect(await harvester.refresh(), 0);
    expect(calls, kMovieBoxHindiFeeds.length);
  });

  test('only MovieBox rows are harvested', () async {
    final SourceLibrary library = await _library();
    final SourceEntry source = library.installedSources.first;
    library.setSourceInstalled(source, false);
    final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
      library: library,
      homePage: _fakeHome,
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );
    expect(await harvester.refresh(), 0);
  });

  test('Japan feeds ask for the country list without an invalid genre',
      () async {
    final SourceLibrary library = await _library();
    final List<String> requested = <String>[];
    final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        requested.add(data);
        return const ExtensionHomePage();
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );
    await harvester.refresh();
    expect(
      requested,
      containsAll(<String>[
        '2|2;classify=Hindi dub;country=Japan',
        '1|1;classify=Hindi dub;country=Japan',
        '1|1006;classify=Hindi dub;country=Japan',
        '2|2;country=Japan;genre=Animation',
        '1|1;country=Japan',
        '1|2;country=Japan',
        '1|1006',
      ]),
    );
    expect(
      requested.where(
        (String data) =>
            data.contains('classify=Hindi dub') &&
            data.contains('country=Japan') &&
            data.contains('genre=Animation'),
      ),
      isEmpty,
    );
  });

  test('generic catalogue rows need a real audio tag', () async {
    final SourceLibrary library = await _library();
    final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        if (data != '1|1006' || page != 1) {
          return const ExtensionHomePage();
        }
        return const ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(
              name: 'Anime',
              items: <ExtensionSearchResult>[
                ExtensionSearchResult(
                  name: 'Black Clover [Hindi]',
                  url: 'https://moviebox.example/black-clover-hindi',
                  apiName: 'MovieBox',
                  type: 'TvSeries',
                ),
                ExtensionSearchResult(
                  name: 'Black Clover [Tamil]',
                  url: 'https://moviebox.example/black-clover-tamil',
                  apiName: 'MovieBox',
                  type: 'TvSeries',
                ),
                ExtensionSearchResult(
                  name: 'Unrelated Show',
                  url: 'https://moviebox.example/unrelated',
                  apiName: 'MovieBox',
                  type: 'TvSeries',
                ),
              ],
            ),
          ],
        );
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );
    await harvester.refresh();
    expect(
      harvester.index.languagesFor(_title('Black Clover'), ContentType.anime),
      containsAll(<String>['hindi', 'tamil']),
    );
    expect(
      harvester.index.languagesFor(_title('Unrelated Show'), ContentType.anime),
      isEmpty,
    );
  });

  test('a search-only synonym never borrows another work\'s Hindi record',
      () async {
    final SourceLibrary library = await _library();
    final SourceLanguageIndex index = SourceLanguageIndex(library.settings);
    index.recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Black Clover [Hindi]',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
        kind: 'series',
      ),
    ]);

    final MediaTitle petit = _title(
      'Petit Clover Advance',
      year: 2023,
      searchAliases: const <String>['Black Clover'],
    );
    expect(index.languagesFor(petit, ContentType.anime), isEmpty);
    expect(
      index.languagesFor(_title('Black Clover'), ContentType.anime),
      contains('hindi'),
    );
  });

  test('multiplication sign folds to x before matching', () {
    expect(
      normalizedTitleKey('SPY×FAMILY'),
      normalizedTitleKey('Spy x Family'),
    );
    expect(normalizedTitleKey('SPY×FAMILY [Hindi]'), 'spyxfamily');
  });

  test('audit separates a near match from a real entry', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    final SourceLanguageIndex index = harvester.index;
    index.recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Spy x Family',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
      ),
    ]);
    expect(
      index.auditReason(_title('Spy Family'), ContentType.anime),
      startsWith('alias_near_miss:'),
    );
    expect(
      index.auditReason(_title('Steins;Gate'), ContentType.anime),
      'index_miss',
    );
  });

  test('season and part decorations fold before matching', () {
    expect(
      normalizedTitleKey('Mushoku Tensei 2nd Season [Hindi]'),
      normalizedTitleKey('Mushoku Tensei'),
    );
    expect(
      normalizedTitleKey('Some Show Season 1-2'),
      normalizedTitleKey('Some Show'),
    );
    expect(
      normalizedTitleKey('Some Show Part 1-2 [Tamil]'),
      normalizedTitleKey('Some Show'),
    );
    expect(
      normalizedTitleKey('Some Show Final Season'),
      normalizedTitleKey('Some Show'),
    );
  });

  test('a multi-season listing can prove its older show', () async {
    final SourceLibrary library = await _library();
    final SourceLanguageIndex index = SourceLanguageIndex(library.settings);
    index.recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Demon Slayer S1-S5 (2024)',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
        year: 2024,
        seasonStart: 1,
        seasonEnd: 5,
        kind: 'series',
      ),
    ]);
    expect(
      index.languagesFor(_title('Demon Slayer', year: 2019), ContentType.anime),
      contains('hindi'),
    );
  });

  test('a same-name remake still fails the season-adjusted year guard',
      () async {
    final SourceLibrary library = await _library();
    final SourceLanguageIndex index = SourceLanguageIndex(library.settings);
    index.recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Fruits Basket S1-S3 (2021)',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
        year: 2021,
        seasonStart: 1,
        seasonEnd: 3,
        kind: 'series',
      ),
    ]);
    expect(
      index.languagesFor(
          _title('Fruits Basket', year: 2001), ContentType.anime),
      isEmpty,
    );
  });

  test('a new feed version re-harvests despite a recent successful run',
      () async {
    final SourceLibrary library = await _library();
    final int now = DateTime.now().millisecondsSinceEpoch;
    library.settings.setPrefInt(SourceLanguageIndex.updatedAtKey, now);
    library.settings.setPrefInt(SourceLanguageIndex.attemptAtKey, now);
    int calls = 0;
    final MovieBoxHindiIndex harvester = MovieBoxHindiIndex(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        return const ExtensionHomePage();
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );
    await harvester.refreshIfStale();
    expect(calls, greaterThan(0));
  });

  test('a successful harvest stores the current feed version', () async {
    final MovieBoxHindiIndex harvester = await _harvestedIndex();
    expect(
      harvester.library.settings.getPref<int>(
        SourceLanguageIndex.feedVersionKey,
        0,
      ),
      kMovieBoxHindiFeedVersion,
    );
  });

  test('a relaunch with the same MovieBox build reads the stored index',
      () async {
    final MovieBoxHindiIndex first = await _harvestedIndex();
    int calls = 0;
    final MovieBoxHindiIndex second = MovieBoxHindiIndex(
      library: first.library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        return const ExtensionHomePage();
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );

    expect(await second.refreshIfStale(), 0);
    expect(calls, 0);
    expect(
      first.index.languagesFor(_title('Demon Slayer'), ContentType.anime),
      contains('hindi'),
    );
  });

  test('a new MovieBox build re-harvests despite a fresh stored index',
      () async {
    final MovieBoxHindiIndex first = await _harvestedIndex();
    final SourceEntry source = first.library.installedSources.first;
    // Simulate the repository installing a newer build.
    first.library.settings.setPrefString(
      'sources.source.${source.id}.version',
      '2.0',
    );
    int calls = 0;
    final MovieBoxHindiIndex second = MovieBoxHindiIndex(
      library: first.library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        return const ExtensionHomePage();
      },
      extensionLoader: (String path) async => const <ExtensionProvider>[],
    );

    await second.refreshIfStale();

    expect(calls, greaterThan(0));
  });
}
