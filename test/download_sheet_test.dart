import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/downloads/download_link_picker.dart';
import 'package:movexa/features/detail/download_sheet.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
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
  ],
);

void main() {
  testWidgets('download sheet seeds the match that already resolved',
      (WidgetTester tester) async {
    final SourceLibrary library = SourceLibrary(await testSettings());
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _draft,
    );
    final SourceEntry source = repo.sources.single;
    library.setSourceInstalled(source, true);
    library.setPriority(repo.sources);

    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      extensionLoader: (String path) async => <ExtensionProvider>[
        ExtensionProvider(name: 'Source A', pluginPath: path),
      ],
    );
    final SourceAutoResolveController controller = SourceAutoResolveController(
      resolver: resolver,
      request: const SourceResolveRequest(
        title: 'Overgeared',
        kind: SourceKind.streaming,
      ),
    );
    controller.applyMatch(
      SourceAutoMatch(
        source: source,
        provider: 'Source A',
        result: const ExtensionSearchResult(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
        ),
        query: 'Overgeared',
        media: const ExtensionMedia(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: '1', episode: 1),
            ExtensionEpisode(name: 'Episode 2', data: '2', episode: 2),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showTitleDownloadSheet(
                  context,
                  title: 'Overgeared',
                  controller: controller,
                  initialEpisode: 2,
                  linkLoader: (String provider, String data) async =>
                      <ExtensionLink>[
                    ExtensionLink(
                      url: 'https://example.com/$data.mp4',
                      name: '1080p',
                      isM3u8: false,
                    ),
                  ],
                  sizeLoader: (DownloadLinkChoice choice) async =>
                      choice.link.url.contains('/2.mp4')
                          ? 312 * 1024 * 1024
                          : 180 * 1024 * 1024,
                ),
                child: const Text('Open download sheet'),
              ),
            ),
          ),
        ),
        await testSettings(),
      ),
    );
    await tester.tap(find.text('Open download sheet'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 2 episodes · 312 MB'), findsOneWidget);
    expect(find.text('Download 1 episode · 312 MB'), findsOneWidget);
    expect(find.textContaining('312 MB'), findsWidgets);
  });

  testWidgets('download sheet adds up the real sizes of the selection',
      (WidgetTester tester) async {
    final SourceLibrary library = SourceLibrary(await testSettings());
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _draft,
    );
    final SourceEntry source = repo.sources.single;
    library.setSourceInstalled(source, true);
    library.setPriority(repo.sources);

    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      extensionLoader: (String path) async => <ExtensionProvider>[
        ExtensionProvider(name: 'Source A', pluginPath: path),
      ],
    );
    final SourceAutoResolveController controller = SourceAutoResolveController(
      resolver: resolver,
      request: const SourceResolveRequest(
        title: 'Overgeared',
        kind: SourceKind.streaming,
      ),
    );
    controller.applyMatch(
      SourceAutoMatch(
        source: source,
        provider: 'Source A',
        result: const ExtensionSearchResult(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
        ),
        query: 'Overgeared',
        media: const ExtensionMedia(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(name: 'Episode 1', data: '1', episode: 1),
            ExtensionEpisode(name: 'Episode 2', data: '2', episode: 2),
          ],
        ),
      ),
    );

    Future<List<ExtensionLink>> links(String provider, String data) async {
      return <ExtensionLink>[
        ExtensionLink(
          url: 'https://example.com/$data.mp4',
          name: '1080p',
          isM3u8: false,
        ),
      ];
    }

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showTitleDownloadSheet(
                  context,
                  title: 'Overgeared',
                  controller: controller,
                  linkLoader: links,
                  sizeLoader: (DownloadLinkChoice choice) async =>
                      choice.link.url.contains('/1.mp4')
                          ? 700 * 1024 * 1024
                          : 600 * 1024 * 1024,
                ),
                child: const Text('Open download sheet'),
              ),
            ),
          ),
        ),
        await testSettings(),
      ),
    );
    await tester.tap(find.text('Open download sheet'));
    await tester.pumpAndSettle();

    expect(find.text('2 of 2 episodes · 1.27 GB'), findsOneWidget);
    expect(find.text('Download 2 episodes · 1.27 GB'), findsOneWidget);
  });

  testWidgets(
      'download sheet preselect skips a season 0 special when regular '
      'episodes carry no season', (WidgetTester tester) async {
    final SourceLibrary library = SourceLibrary(await testSettings());
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _draft,
    );
    final SourceEntry source = repo.sources.single;
    library.setSourceInstalled(source, true);
    library.setPriority(repo.sources);

    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      extensionLoader: (String path) async => <ExtensionProvider>[
        ExtensionProvider(name: 'Source A', pluginPath: path),
      ],
    );
    final SourceAutoResolveController controller = SourceAutoResolveController(
      resolver: resolver,
      request: const SourceResolveRequest(
        title: 'Avatar: The Last Airbender',
        kind: SourceKind.streaming,
      ),
    );
    controller.applyMatch(
      SourceAutoMatch(
        source: source,
        provider: 'Source A',
        result: const ExtensionSearchResult(
          name: 'Avatar: The Last Airbender',
          url: 'https://example.com/avatar',
          apiName: 'Source A',
        ),
        query: 'Avatar: The Last Airbender',
        media: const ExtensionMedia(
          name: 'Avatar: The Last Airbender',
          url: 'https://example.com/avatar',
          apiName: 'Source A',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(
              name: 'Unaired Pilot',
              data: 'special',
              episode: 1,
              season: 0,
            ),
            ExtensionEpisode(name: 'Aang', data: 's1e1', episode: 1),
            ExtensionEpisode(name: 'Warriors', data: 's1e2', episode: 2),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showTitleDownloadSheet(
                  context,
                  title: 'Avatar: The Last Airbender',
                  controller: controller,
                  initialEpisode: 1,
                  initialSeason: 1,
                  linkLoader: (String provider, String data) async =>
                      <ExtensionLink>[
                    ExtensionLink(
                      url: 'https://example.com/$data.mp4',
                      name: '1080p',
                      isM3u8: false,
                    ),
                  ],
                  sizeLoader: (DownloadLinkChoice choice) async =>
                      choice.link.url.contains('/special.mp4')
                          ? 50 * 1024 * 1024
                          : 312 * 1024 * 1024,
                ),
                child: const Text('Open download sheet'),
              ),
            ),
          ),
        ),
        await testSettings(),
      ),
    );
    await tester.tap(find.text('Open download sheet'));
    await tester.pumpAndSettle();

    expect(find.text('1 of 3 episodes · 312 MB'), findsOneWidget);
  });

  testWidgets(
      'download language follows the detail drawer and filters episodes',
      (WidgetTester tester) async {
    final AppSettingsController settings = await testSettings(
      <String, Object>{'settings_prefs.detail.audio.tt-42': 'Hindi'},
    );
    final SourceLibrary library = SourceLibrary(settings);
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _draft,
    );
    final SourceEntry source = repo.sources.single;
    library.setSourceInstalled(source, true);
    library.setPriority(repo.sources);

    final SourceAutoResolver resolver = SourceAutoResolver(
      library: library,
      extensionLoader: (String path) async => <ExtensionProvider>[
        ExtensionProvider(name: 'Source A', pluginPath: path),
      ],
    );
    final SourceAutoResolveController controller = SourceAutoResolveController(
      resolver: resolver,
      request: const SourceResolveRequest(
        title: 'Overgeared',
        kind: SourceKind.streaming,
      ),
    );
    controller.applyMatch(
      SourceAutoMatch(
        source: source,
        provider: 'Source A',
        result: const ExtensionSearchResult(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
        ),
        query: 'Overgeared',
        media: const ExtensionMedia(
          name: 'Overgeared',
          url: 'https://example.com/overgeared',
          apiName: 'Source A',
          episodes: <ExtensionEpisode>[
            ExtensionEpisode(
              name: 'Episode 1',
              data: '1',
              episode: 1,
              dub: 'Hindi Dub',
            ),
            ExtensionEpisode(
              name: 'Episode 2',
              data: '2',
              episode: 2,
              dub: 'English Dub',
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showTitleDownloadSheet(
                  context,
                  title: 'Overgeared',
                  titleId: 'tt-42',
                  controller: controller,
                ),
                child: const Text('Open download sheet'),
              ),
            ),
          ),
        ),
        settings,
      ),
    );
    await tester.tap(find.text('Open download sheet'));
    await tester.pumpAndSettle();

    // The pinned Hindi choice wins over the content-language default, and the
    // English-only episode is filtered out.
    expect(find.text('Hindi Dub'), findsOneWidget);
    expect(find.text('Episode 1'), findsOneWidget);
    expect(find.text('Episode 2'), findsNothing);
  });
}
