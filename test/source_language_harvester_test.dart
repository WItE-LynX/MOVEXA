import 'dart:async'; // ignore: unnecessary_import

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/core/ui/poster_badges.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/settings/content_language_sheet.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_capabilities.dart';
import 'package:movexa/features/sources/source_language_detector.dart';
import 'package:movexa/features/sources/source_language_harvester.dart';
import 'package:movexa/features/sources/source_language_index.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';

import 'test_harness.dart';

Future<SourceLibrary> _library(List<String> names) async {
  final SourceLibrary library = SourceLibrary(await testSettings());
  final SourceRepo repo = library.addRemoteRepo(
    'cloudstream',
    url: 'https://example.com/index.json',
    kind: SourceKind.streaming,
    draft: RemoteRepoDraft(
      name: 'Test repo',
      author: 'Test',
      sources: <RemoteSourceDraft>[
        for (final String name in names)
          RemoteSourceDraft(
            name: name,
            language: 'en',
            version: '1.0',
            pluginUrl: 'https://example.com/$name.cs3',
          ),
      ],
    ),
  );
  for (final SourceEntry source in repo.sources) {
    library.setSourceInstalled(source, true);
    library.recordExtensionInstall(
      source,
      provider: source.name,
      path: '/tmp/${source.name}.cs3',
    );
  }
  library.setPriority(repo.sources);
  return library;
}

Future<List<ExtensionProvider>> _loader(String path) async {
  final String name = path.split('/').last.replaceAll('.cs3', '');
  return <ExtensionProvider>[
    ExtensionProvider(name: name, pluginPath: path),
  ];
}

MediaTitle _title(
  String name, {
  int year = 2024,
  String type = 'Movie',
}) {
  return MediaTitle(
    id: 'tmdb-$name',
    title: name,
    tagline: '',
    synopsis: '',
    type: type,
    year: year,
    rating: 8,
    genres: const <String>['Action'],
    artIndex: 1,
  );
}

ExtensionMedia _media(String name) {
  return ExtensionMedia(
    name: name,
    url: 'https://example.com/$name',
    apiName: 'AllMovieLand',
    type: 'Movie',
    episodes: const <ExtensionEpisode>[
      ExtensionEpisode(name: '1', data: 'episode-1', dub: 'Hindi'),
    ],
  );
}

void main() {
  test('a source home scan stores every tagged audio language', () async {
    final SourceLibrary library = await _library(<String>['AllMovieLand']);
    int calls = 0;
    final SourceLanguageHarvester harvester = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        if (page != 1) return const ExtensionHomePage();
        return const ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(
              name: 'Dubs',
              items: <ExtensionSearchResult>[
                ExtensionSearchResult(
                  name: 'Kalki 2898-AD [Hindi]',
                  url: 'https://example.com/kalki',
                  apiName: 'AllMovieLand',
                  type: 'Movie',
                ),
                ExtensionSearchResult(
                  name: 'Vikram [Tamil]',
                  url: 'https://example.com/vikram',
                  apiName: 'AllMovieLand',
                  type: 'Movie',
                ),
                ExtensionSearchResult(
                  name: 'Plain Movie',
                  url: 'https://example.com/plain',
                  apiName: 'AllMovieLand',
                  type: 'Movie',
                ),
              ],
            ),
          ],
        );
      },
      extensionLoader: _loader,
      pageDelay: Duration.zero,
    );
    addTearDown(harvester.dispose);

    await harvester.runNow();

    final SourceLanguageIndex index = SourceLanguageIndex(library.settings);
    expect(
      index.languagesFor(_title('Kalki 2898-AD'), ContentType.movieTv),
      contains('hindi'),
    );
    expect(
      index.languagesFor(_title('Vikram'), ContentType.movieTv),
      contains('tamil'),
    );
    expect(
      index.languagesFor(_title('Plain Movie'), ContentType.movieTv),
      isEmpty,
    );
    expect(calls, 1);
  });

  test('a relaunch reads the stored home scan instead of asking again',
      () async {
    final SourceLibrary library = await _library(<String>['AllMovieLand']);
    int firstCalls = 0;
    final SourceLanguageHarvester first = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        firstCalls++;
        if (page != 1) return const ExtensionHomePage();
        return const ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(
              name: 'Dubs',
              items: <ExtensionSearchResult>[
                ExtensionSearchResult(
                  name: 'Kalki 2898-AD [Hindi]',
                  url: 'https://example.com/kalki',
                  apiName: 'AllMovieLand',
                  type: 'Movie',
                ),
              ],
            ),
          ],
        );
      },
      extensionLoader: _loader,
      pageDelay: Duration.zero,
    );
    await first.runNow();
    first.dispose();
    expect(firstCalls, 1);

    int secondCalls = 0;
    final SourceLanguageHarvester second = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        secondCalls++;
        return const ExtensionHomePage();
      },
      extensionLoader: _loader,
      pageDelay: Duration.zero,
    );
    addTearDown(second.dispose);

    await second.runNow();

    expect(secondCalls, 0);
    expect(
      SourceLanguageIndex(library.settings)
          .languagesFor(_title('Kalki 2898-AD'), ContentType.movieTv),
      contains('hindi'),
    );
  });

  test('a timed-out home page resumes instead of marking the source done',
      () async {
    final SourceLibrary library = await _library(<String>['AllMovieLand']);
    final Completer<ExtensionHomePage> hang = Completer<ExtensionHomePage>();
    final List<int> pages = <int>[];
    final SourceLanguageHarvester harvester = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) {
        pages.add(page);
        if (page == 1) {
          return Future<ExtensionHomePage>.value(
            const ExtensionHomePage(
              hasNext: true,
              lists: <ExtensionHomeList>[
                ExtensionHomeList(
                  name: 'Dubs',
                  items: <ExtensionSearchResult>[
                    ExtensionSearchResult(
                      name: 'Kalki 2898-AD [Hindi]',
                      url: 'https://example.com/kalki',
                      apiName: 'AllMovieLand',
                      type: 'Movie',
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        return hang.future;
      },
      extensionLoader: _loader,
      homeTimeout: const Duration(milliseconds: 50),
      pageDelay: Duration.zero,
    );
    addTearDown(harvester.dispose);

    await harvester.runNow();

    expect(pages, <int>[1, 2]);
    expect(
      SourceLanguageIndex(library.settings)
          .languagesFor(_title('Kalki 2898-AD'), ContentType.movieTv),
      contains('hindi'),
    );

    int resumedAt = 0;
    final SourceLanguageHarvester second = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        resumedAt = page;
        return const ExtensionHomePage();
      },
      extensionLoader: _loader,
      homeTimeout: const Duration(milliseconds: 50),
      pageDelay: Duration.zero,
    );
    addTearDown(second.dispose);

    await second.runNow();

    expect(resumedAt, 2);
  });

  test('per-title harvest runs without a chosen language and is reused',
      () async {
    final SourceLibrary library = await _library(<String>['AllMovieLand']);
    final MediaTitle title = _title('Kalki 2898-AD');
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
            name: 'Kalki 2898-AD [Hindi]',
            url: 'https://example.com/kalki',
            apiName: provider,
            type: 'Movie',
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async =>
          _media(name ?? 'Kalki 2898-AD'),
      extensionLoader: _loader,
      linksLoader: ({
        required String provider,
        required String data,
      }) async =>
          const ExtensionLinks(
        links: <ExtensionLink>[],
        subtitles: <ExtensionSubtitle>[],
      ),
    );
    final SourceLanguageHarvester harvester = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async =>
          const ExtensionHomePage(),
      extensionLoader: _loader,
      detector: detector,
      pageDelay: Duration.zero,
    );
    harvester.offerCatalogue(ContentType.movieTv, <MediaTitle>[title]);

    await harvester.runNow();

    expect(searches, 1);
    expect(
      SourceCapabilityStore(library.settings).audioForTitle(title.id),
      contains('hindi'),
    );
    final Set<String> observed = <String>{
      ...SourceCapabilityStore(library.settings).audioForTitle(title.id),
      ...SourceLanguageIndex(library.settings)
          .languagesFor(title, ContentType.movieTv),
    };
    expect(
      posterLanguageBadge(
        title,
        ContentType.movieTv,
        'Hindi',
        observedAudio: observed,
      ),
      'HINDI',
    );

    harvester.dispose();
    detector.dispose();

    int secondSearches = 0;
    final SourceLanguageDetector detector2 = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        secondSearches++;
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async =>
          null,
      extensionLoader: _loader,
      linksLoader: ({
        required String provider,
        required String data,
      }) async =>
          const ExtensionLinks(
        links: <ExtensionLink>[],
        subtitles: <ExtensionSubtitle>[],
      ),
    );
    final SourceLanguageHarvester second = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async =>
          const ExtensionHomePage(),
      extensionLoader: _loader,
      detector: detector2,
      pageDelay: Duration.zero,
    );
    addTearDown(second.dispose);
    second.offerCatalogue(ContentType.movieTv, <MediaTitle>[title]);

    await second.runNow();

    expect(secondSearches, 0);
    expect(
      SourceCapabilityStore(library.settings).audioForTitle(title.id),
      contains('hindi'),
    );
  });

  test('per-title harvesting asks MovieBox before other extensions', () async {
    final SourceLibrary library = await _library(
      <String>['AllMovieLand', 'MovieBox'],
    );
    final List<String> order = <String>[];
    final SourceLanguageDetector detector = SourceLanguageDetector(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        order.add(provider);
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Kalki 2898-AD [Hindi]',
            url: 'https://example.com/$provider/kalki',
            apiName: provider,
            type: 'Movie',
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async =>
          _media(name ?? 'Kalki 2898-AD'),
      extensionLoader: _loader,
      linksLoader: ({
        required String provider,
        required String data,
      }) async =>
          const ExtensionLinks(
        links: <ExtensionLink>[],
        subtitles: <ExtensionSubtitle>[],
      ),
    );
    addTearDown(detector.dispose);

    await detector.harvest(
      _title('Kalki 2898-AD'),
      ContentType.movieTv,
    );

    expect(order.first, 'MovieBox');
  });

  testWidgets('installing a source after a completed harvest starts a new one',
      (WidgetTester tester) async {
    final SourceLibrary library = await _library(<String>['ExistingSource']);
    int calls = 0;
    final SourceLanguageHarvester harvester = SourceLanguageHarvester(
      library: library,
      homePage: ({
        required String provider,
        required String data,
        required int page,
        bool silent = true,
      }) async {
        calls++;
        if (provider != 'AllMovieLand' || page != 1) {
          return const ExtensionHomePage();
        }
        return const ExtensionHomePage(
          lists: <ExtensionHomeList>[
            ExtensionHomeList(
              name: 'Dubs',
              items: <ExtensionSearchResult>[
                ExtensionSearchResult(
                  name: 'Kalki 2898-AD [Hindi]',
                  url: 'https://example.com/kalki',
                  apiName: 'AllMovieLand',
                  type: 'Movie',
                ),
              ],
            ),
          ],
        );
      },
      extensionLoader: _loader,
      startDelay: const Duration(milliseconds: 50),
      retryDelay: const Duration(hours: 1),
      pageDelay: Duration.zero,
    );
    addTearDown(harvester.dispose);
    await tester.pumpWidget(const SizedBox.shrink());

    // The app settles with only the existing source installed.
    harvester.start();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    final int before = calls;
    expect(before, greaterThan(0));

    // The install happens while the app is already running, after a completed
    // harvest, with no Home visit and no content-language choice.
    final SourceRepo repo = library.addRemoteRepo(
      'cloudstream',
      url: 'https://example.com/other.json',
      kind: SourceKind.streaming,
      draft: const RemoteRepoDraft(
        name: 'Second repo',
        author: 'Test',
        sources: <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'AllMovieLand',
            language: 'en',
            version: '1.0',
            pluginUrl: 'https://example.com/all.cs3',
          ),
        ],
      ),
    );
    library.setSourceInstalled(repo.sources.first, true);
    library.recordExtensionInstall(
      repo.sources.first,
      provider: 'AllMovieLand',
      path: '/tmp/AllMovieLand.cs3',
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));

    expect(calls, greaterThan(before));
    expect(
      SourceLanguageIndex(library.settings)
          .languagesFor(_title('Kalki 2898-AD'), ContentType.movieTv),
      contains('hindi'),
    );
    harvester.dispose();
  });

  testWidgets('badge follows a content language change without inherited deps',
      (WidgetTester tester) async {
    final settings = await testSettings(
      <String, Object>{'content_prefs.language': 'Japanese'},
    );
    const MediaTitle title = MediaTitle(
      id: 'tmdb-lang-switch',
      title: 'Language Switch',
      tagline: '',
      synopsis: '',
      type: 'Movie',
      year: 2026,
      rating: 8,
      genres: <String>['Action'],
      artIndex: 1,
      originalLanguage: 'Japanese',
      dubLanguages: <String>['Hindi'],
    );
    await tester.pumpWidget(
      testApp(
        PosterLanguageBadge(
          mediaTitle: title,
          type: ContentType.movieTv,
          autoScan: false,
        ),
        settings,
      ),
    );
    await tester.pump();
    expect(find.text('JAPANESE'), findsOneWidget);

    settings.setContentLanguage('Hindi');
    await tester.pump();
    expect(find.text('HINDI'), findsOneWidget);
  });

  testWidgets('a stored capability paints the badge on relaunch without a scan',
      (WidgetTester tester) async {
    final settings = await testSettings();
    final MediaTitle title = _title('Kalki 2898-AD');
    SourceCapabilityStore(settings).recordTitleAudio(
      title.id,
      <String>{'hindi'},
    );
    await tester.pumpWidget(
      testApp(
        PosterLanguageBadge(
          mediaTitle: title,
          type: ContentType.movieTv,
          chosenLanguage: 'Hindi',
          compact: true,
          autoScan: false,
        ),
        settings,
      ),
    );
    await tester.pump();
    expect(find.text('HINDI'), findsOneWidget);
  });

  testWidgets('first-launch sheet asks for a source, not an install',
      (WidgetTester tester) async {
    final settings = await testSettings(
      <String, Object>{'content_prefs.languageChosen': false},
    );
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (BuildContext context) {
            return TextButton(
              onPressed: () =>
                  showContentLanguageSheet(context, firstLaunch: true),
              child: const Text('open'),
            );
          },
        ),
        settings,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('installed source proves'), findsOneWidget);
    expect(find.textContaining('MovieBox'), findsNothing);
    expect(find.textContaining('Install'), findsNothing);
  });
}
