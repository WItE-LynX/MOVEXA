import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_capabilities.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';
import 'package:movexa/features/sources/sources_screen.dart';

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
    RemoteSourceDraft(
      name: 'Source C',
      language: 'en',
      version: '1.0',
      pluginUrl: 'https://example.com/c.cs3',
    ),
  ],
);

Future<SourceLibrary> _libraryWithRepo({
  SourceKind kind = SourceKind.streaming,
}) async {
  final SourceLibrary library = SourceLibrary(await testSettings());
  final SourceRepo repo = library.addRemoteRepo(
    'mangayomi',
    url: 'https://example.com/index.json',
    kind: kind,
    draft: _draft,
  );
  for (final SourceEntry source in repo.sources) {
    library.setSourceInstalled(source, true);
  }
  library.setPriority(repo.sources);
  return library;
}

void main() {
  test('audio labels are deduped and ISO subtitle codes fold to names',
      () async {
    expect(canonicalLanguage('en'), 'english');
    expect(canonicalLanguage('English (CC)'), 'english');
    expect(canonicalLanguage('Tamil'), 'tamil');
    expect(
      audioLanguagesFromText('1080p Hindi + English Audio · Dual Audio'),
      containsAll(<String>['hindi', 'english']),
    );
    expect(audioLanguagesFromText('Dubbed stream'), isEmpty);
    expect(audioLanguagesFromText('Original Audio'), isEmpty);
  });

  test('source pins are stored with the library', () async {
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.resolveSources.first;
    expect(library.sourcePinned(source), isFalse);
    library.setSourcePinned(source, true);
    expect(library.sourcePinned(source), isTrue);
    library.setSourcePinned(source, false);
    expect(library.sourcePinned(source), isFalse);
  });

  test('episode language labels become real title audio observations',
      () async {
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.sourceById(
      library.resolveSources.first.id,
    )!;
    final SourceCapabilityStore store = library.capabilities;

    store.recordMedia(
      source,
      const ExtensionMedia(
        name: 'Title',
        url: 'https://example.com/title',
        apiName: 'Provider',
        episodes: <ExtensionEpisode>[
          ExtensionEpisode(name: '1', data: 'a', dub: 'Hindi Dub'),
          ExtensionEpisode(name: '2', data: 'b', dub: 'English Dub'),
          ExtensionEpisode(name: '3', data: 'c', dub: 'Sub'),
        ],
      ),
      titleId: 'meta-42',
    );

    expect(
      store.audioForTitle('meta-42'),
      containsAll(<String>['hindi', 'english']),
    );
    expect(
      store.audioForTitle('Title'),
      containsAll(<String>['hindi', 'english']),
    );
    expect(
      store.read(source).audioLanguages,
      containsAll(<String>['hindi', 'english']),
    );
  });

  test('capability records media counts and link languages without duplicates',
      () async {
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.sourceById(
      library.resolveSources.first.id,
    )!;
    final SourceCapabilityStore store = library.capabilities;

    expect(store.read(source).measured, isFalse);
    store.recordMedia(
      source,
      const ExtensionMedia(
        name: 'Title',
        url: 'https://example.com/title',
        apiName: 'Provider',
        episodes: <ExtensionEpisode>[],
        subCount: 12,
        dubCount: 4,
      ),
    );
    store.recordLinks(
      source,
      <ExtensionLink>[
        const ExtensionLink(
          url: 'https://example.com/1080',
          name: '1080p Hindi + English',
          isM3u8: true,
        ),
      ],
      <ExtensionSubtitle>[
        const ExtensionSubtitle(
          url: 'https://example.com/en.vtt',
          lang: 'English',
        ),
        const ExtensionSubtitle(
          url: 'https://example.com/en2.vtt',
          lang: 'en',
        ),
        const ExtensionSubtitle(
          url: 'https://example.com/ta.vtt',
          lang: 'Tamil (CC)',
        ),
      ],
    );

    final SourceCapability capability = store.read(source);
    expect(capability.subEpisodes, 12);
    expect(capability.dubEpisodes, 4);
    expect(
        capability.audioLanguages, containsAll(<String>['hindi', 'english']));
    expect(capability.subtitleLanguages,
        containsAll(<String>['english', 'tamil']));
    expect(capability.subtitleLanguages.length, 2);
    expect(capability.score, greaterThan(10));
  });

  test('smart priority puts the source with the most observed languages first',
      () async {
    final SourceLibrary library = await _libraryWithRepo();
    final List<SourceEntry> manual = library.prioritySources;
    expect(
      library.resolveSources.map((SourceEntry source) => source.id),
      manual.map((SourceEntry source) => source.id),
    );

    library.capabilities.recordLinks(
      manual[1],
      <ExtensionLink>[
        const ExtensionLink(
          url: 'https://example.com/hi',
          name: 'Hindi + English + Tamil audio',
          isM3u8: true,
        ),
      ],
      <ExtensionSubtitle>[
        const ExtensionSubtitle(
          url: 'https://example.com/en.vtt',
          lang: 'English',
        ),
        const ExtensionSubtitle(
          url: 'https://example.com/hi.vtt',
          lang: 'Hindi',
        ),
      ],
    );
    library.capabilities.recordLinks(
      manual[2],
      <ExtensionLink>[
        const ExtensionLink(
          url: 'https://example.com/en',
          name: 'English audio',
          isM3u8: true,
        ),
      ],
      const <ExtensionSubtitle>[],
    );

    expect(library.resolveSources.first.id, manual[1].id);
    expect(library.resolveSources[1].id, manual[2].id);
    expect(library.resolveSources.last.id, manual[0].id);

    library.setSmartPriority(false);
    expect(library.resolveSources.first.id, manual[0].id);
  });

  test(
      'an installed extension path is runnable without a stored plugin URL '
      'and is loaded before search', () async {
    final SourceLibrary library = SourceLibrary(await testSettings());
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/old.json',
      kind: SourceKind.streaming,
      draft: const RemoteRepoDraft(
        name: 'Old repo',
        author: 'Test',
        sources: <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'AnimePahe',
            language: 'en',
            version: 'v64',
          ),
        ],
      ),
    );
    final SourceEntry source = repo.sources.single;
    library.setSourceInstalled(source, true);
    library.recordExtensionInstall(
      source,
      provider: 'AnimePahe',
      path: '/tmp/AnimePahe.cs3',
    );
    final List<String> loaded = <String>[];
    final List<String> searched = <String>[];
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      extensionLoader: (String path) async {
        loaded.add(path);
        return const <ExtensionProvider>[
          ExtensionProvider(
              name: 'AnimePahe', pluginPath: '/tmp/AnimePahe.cs3'),
        ];
      },
      search: ({
        required String provider,
        required String query,
      }) async {
        searched.add(provider);
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Overgeared',
            url: 'https://example.com/overgeared',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return ExtensionMedia(
          name: 'Overgeared',
          url: url,
          apiName: provider,
          episodes: const <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: 'episode-1'),
          ],
        );
      },
    );

    expect(
      resolver.candidates(SourceKind.streaming).map(
            (SourceEntry item) => item.id,
          ),
      contains(source.id),
    );
    final SourceAutoMatch? match = await resolver.resolve(
      const SourceResolveRequest(
        title: 'Overgeared',
        kind: SourceKind.streaming,
      ),
    );
    expect(match, isNotNull);
    expect(loaded, <String>['/tmp/AnimePahe.cs3']);
    expect(searched, <String>['AnimePahe']);
  });

  test('a cached lower-ranked match does not bypass the richer source first',
      () async {
    final SourceLibrary library = await _libraryWithRepo();
    final List<SourceEntry> manual = library.prioritySources;
    final SourceEntry cachedSource = manual[0];
    final SourceEntry richer = manual[1];
    for (final SourceEntry source in <SourceEntry>[cachedSource, richer]) {
      library.recordExtensionInstall(
        source,
        provider: 'p-${source.id}',
        path: '/tmp/${source.id}.cs3',
      );
    }
    library.capabilities.recordLinks(
      richer,
      <ExtensionLink>[
        const ExtensionLink(
          url: 'https://example.com/hi',
          name: 'Hindi + English audio',
          isM3u8: true,
        ),
      ],
      <ExtensionSubtitle>[
        const ExtensionSubtitle(
          url: 'https://example.com/en.vtt',
          lang: 'English',
        ),
      ],
    );
    const SourceResolveRequest request = SourceResolveRequest(
      title: 'Test Title',
      kind: SourceKind.streaming,
      year: 2026,
    );
    library.settings.setPrefString(
      request.cacheKey,
      jsonEncode(<String, Object?>{
        'sourceId': cachedSource.id,
        'provider': 'p-${cachedSource.id}',
        'url': 'https://example.com/cached',
        'name': 'Test Title',
        'query': 'Test Title',
      }),
    );
    final List<String> searched = <String>[];
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        searched.add(provider);
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: 'Test Title',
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
        return ExtensionMedia(
          name: 'Test Title',
          url: url,
          apiName: provider,
          episodes: const <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: 'episode-1'),
          ],
        );
      },
    );

    final SourceAutoMatch? match = await resolver.resolve(request);
    expect(match, isNotNull);
    expect(match!.source.id, richer.id);
    expect(searched, isNotEmpty);
    expect(searched.first, 'p-${richer.id}');
    expect(searched, isNot(contains('p-${cachedSource.id}')));
  });

  testWidgets('detail Auto Resolve shows the matched installed source',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.resolveSources.first;
    library.recordExtensionInstall(
      source,
      provider: 'TestProvider',
      path: '/tmp/test-provider.cs3',
    );
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.anime,
    );
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: entry.title.title,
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
        return const ExtensionMedia(
          name: 'Source title',
          url: 'https://example.com/title',
          apiName: 'TestProvider',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: 'episode-1'),
          ],
        );
      },
    );

    await tester.pumpWidget(
      testApp(
        TitleDetailScreen(entry: entry, autoResolver: resolver),
        library.settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('detail-auto-resolve')),
      findsOneWidget,
    );
    expect(find.textContaining('Found'), findsOneWidget);
    expect(find.textContaining(source.name), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail Play never falls back to the local picker',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.anime,
    );

    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    final Finder primary = find.byKey(
      const ValueKey<String>('detail-primary'),
    );
    await tester.ensureVisible(primary);
    await tester.tap(primary);
    await tester.pumpAndSettle();

    expect(find.text('No source installed'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('local-player-picker')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('player-pick-video')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Sources tab lists installed extensions under their provider',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry first = library.resolveSources.first;
    library.recordExtensionInstall(
      first,
      provider: 'NativeProvider',
      path: '/tmp/test-provider.cs3',
    );

    await tester.pumpWidget(testApp(const SourcesScreen(), library.settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sources-installed-header')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sources-provider-mangayomi')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('sources-installed-${first.id}')),
      findsOneWidget,
    );
    expect(find.textContaining('NativeProvider'), findsOneWidget);
    expect(find.textContaining('Mangayomi'), findsWidgets);

    await tester.tap(
      find.byKey(ValueKey<String>('sources-installed-toggle-${first.id}')),
    );
    await tester.pumpAndSettle();
    expect(library.sourceEnabled(first), isFalse);
    expect(find.text('OFF'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail Wrong title pins the result the viewer picks',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.resolveSources.first;
    library.recordExtensionInstall(
      source,
      provider: 'TestProvider',
      path: '/tmp/test-provider.cs3',
    );
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.anime,
    );
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        final bool corrected = query == 'Corrected Title';
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: corrected ? 'Corrected Title' : entry.title.title,
            url: corrected
                ? 'https://example.com/corrected'
                : 'https://example.com/title',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return ExtensionMedia(
          name: url.contains('corrected') ? 'Corrected Title' : 'Source title',
          url: url,
          apiName: provider,
          episodes: const <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: 'episode-1'),
          ],
        );
      },
    );

    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry, autoResolver: resolver),
          library.settings),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final Finder wrong =
        find.byKey(const ValueKey<String>('detail-wrong-title'));
    await tester.ensureVisible(wrong);
    await tester.pumpAndSettle();
    await tester.tap(wrong);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('wrong-title-sheet')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('wrong-title-search')),
      'Corrected Title',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('wrong-title-result-0')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Found “Corrected Title”'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('detail-source-pill')),
        matching: find.text(source.name),
      ),
      findsOneWidget,
    );

    // Reopening the sheet marks the pinned result with the CURRENT badge.
    await tester.ensureVisible(wrong);
    await tester.pumpAndSettle();
    await tester.tap(wrong);
    await tester.pumpAndSettle();
    expect(find.text('CURRENT'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('resolver dot menu exposes Cloudflare, sign-in and settings',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.resolveSources.first;
    library.recordExtensionInstall(
      source,
      provider: 'TestProvider',
      path: '/tmp/test-provider.cs3',
    );
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.anime,
    );
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: entry.title.title,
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
        return const ExtensionMedia(
          name: 'Source title',
          url: 'https://example.com/title',
          apiName: 'TestProvider',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: 'episode-1'),
          ],
        );
      },
    );

    await tester.pumpWidget(
      testApp(
        TitleDetailScreen(entry: entry, autoResolver: resolver),
        library.settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final Finder menu =
        find.byKey(const ValueKey<String>('detail-source-menu'));
    expect(menu, findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();

    expect(find.text('Solve Cloudflare'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Source settings'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('source picker searches, filters and pins installed sources',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library = await _libraryWithRepo();
    final SourceEntry source = library.resolveSources.first;
    library.recordExtensionInstall(
      source,
      provider: 'TestProvider',
      path: '/tmp/test-provider.cs3',
    );
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.anime,
    );
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return const <ExtensionSearchResult>[];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return null;
      },
    );

    await tester.pumpWidget(
      testApp(
        TitleDetailScreen(entry: entry, autoResolver: resolver),
        library.settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('detail-source-pill')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('source-picker-search')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('source-picker-tab-all')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('source-picker-tab-mangayomi')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('source-picker-search')),
      'Source A',
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey<String>('source-picker-${source.id}')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(ValueKey<String>('source-picker-pin-${source.id}')),
    );
    await tester.pumpAndSettle();
    expect(library.sourcePinned(source), isTrue);
    expect(find.text('PINNED'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('manga detail keeps a source resolver row without runnable code',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.manga,
    );

    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('detail-auto-resolve')),
      findsOneWidget,
    );
    expect(
      find.textContaining('No runnable manga source yet'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('manga detail resolver searches the manga shelf',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final SourceLibrary library =
        await _libraryWithRepo(kind: SourceKind.manga);
    final SourceEntry source = library.resolveSources.first;
    library.recordExtensionInstall(
      source,
      provider: 'MangaProvider',
      path: '/tmp/manga-provider.cs3',
    );
    final CatalogueEntry entry = MockCatalogue.all.firstWhere(
      (CatalogueEntry item) => item.contentType == ContentType.manga,
    );
    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      search: ({
        required String provider,
        required String query,
      }) async {
        return <ExtensionSearchResult>[
          ExtensionSearchResult(
            name: entry.title.title,
            url: 'https://example.com/manga',
            apiName: provider,
          ),
        ];
      },
      mediaLoader: ({
        required String provider,
        required String url,
        String? name,
      }) async {
        return const ExtensionMedia(
          name: 'Manga title',
          url: 'https://example.com/manga',
          apiName: 'MangaProvider',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(name: 'Chapter 1', data: 'chapter-1'),
          ],
        );
      },
    );

    await tester.pumpWidget(
      testApp(
        TitleDetailScreen(entry: entry, autoResolver: resolver),
        library.settings,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.textContaining('Found'), findsOneWidget);
    expect(find.textContaining('chapter found'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
