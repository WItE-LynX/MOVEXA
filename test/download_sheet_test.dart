import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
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

    expect(find.text('1 of 2 episodes'), findsOneWidget);
    expect(find.text('Download 1 episode'), findsOneWidget);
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
