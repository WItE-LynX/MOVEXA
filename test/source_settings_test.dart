import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/settings/metadata_settings_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/sources/ecosystem_sources_screen.dart';
import 'package:movexa/features/sources/providers_hub_screen.dart';
import 'package:movexa/features/sources/source_health_screen.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';
import 'package:movexa/features/sources/source_priority_screen.dart';
import 'package:movexa/features/sources/sources_screen.dart';
import 'package:movexa/features/sources/stremio_addons_screen.dart';

import 'test_harness.dart';

const RemoteRepoDraft _fakeRepo = RemoteRepoDraft(
  name: 'example.com',
  author: 'Local',
  sources: <RemoteSourceDraft>[
    RemoteSourceDraft(
      name: 'Sample Streaming Source 1',
      language: 'en',
      version: 'v1.0.0',
      description: 'Local preview · no remote code',
    ),
    RemoteSourceDraft(
      name: 'Sample Streaming Source 2',
      language: 'en',
      version: 'v1.0.0',
      description: 'Local preview · no remote code',
    ),
    RemoteSourceDraft(
      name: 'Sample Streaming Source 3',
      language: 'en',
      version: 'v1.0.0',
      description: 'Local preview · no remote code',
    ),
  ],
);

void main() {
  setUp(() {
    SourceRepoFetcher.loader = (String url) async => _fakeRepo;
  });

  tearDown(() {
    SourceRepoFetcher.loader = fetchRemoteRepo;
  });

  testWidgets('Settings opens Source settings and saves updates and region',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'sources',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sources'));
    await tester.pumpAndSettle();

    expect(find.text('Providers'), findsOneWidget);
    expect(find.text('0 enabled'), findsOneWidget);
    expect(find.text('Source Priority'), findsOneWidget);
    expect(find.text('Source health'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-updates-switch')),
    );
    await tester.pumpAndSettle();
    expect(settings.getPref<bool>('sources.updates', true), isFalse);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-settings-region')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Streaming region'), findsWidgets);
    await tester.tap(
      find.byKey(const ValueKey<String>('source-region-US')),
    );
    await tester.pumpAndSettle();
    expect(settings.metadataRegion, 'US');
    expect(find.textContaining('· US'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Sources tab header opens the source settings screen',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SourcesScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('sources-settings-button')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('sources-settings-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Source Priority'), findsOneWidget);
    expect(find.text('Source health'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('source-updates-switch')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Providers hub starts empty and the add-repo flow fills it',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProvidersHubScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('0 sources ready'), findsOneWidget);
    expect(find.text('MOVEXA'), findsOneWidget);
    expect(find.text('Mangayomi'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('provider-row-mangayomi')),
    );
    await tester.pumpAndSettle();
    expect(find.text('No installed sources'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-add-repo')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('add-repo-kind-streaming')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('add-repo-kind-manga')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('add-repo-kind-novel')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('add-repo-kind-streaming')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add Anime repository'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('source-repo-url')),
      'https://example.com/index.json',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('Sample Streaming Source 1'), findsOneWidget);
    expect(
        settings.getPref<String>('sources.custom.mangayomi', ''), isNotEmpty);

    await tester.ensureVisible(find.text('Install').first);
    await tester.tap(find.text('Install').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 of 3 installed'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-tab-installed')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sample Streaming Source 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Source Priority changes the try limit and reorders rows',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final SourceLibrary library = SourceLibrary(settings);
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _fakeRepo,
    );
    for (final SourceEntry source in repo.sources) {
      library.setSourceInstalled(source, true);
    }

    await tester.pumpWidget(testApp(const SourcePriorityScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Try the top 10 sources'), findsOneWidget);
    expect(find.text('Sample Streaming Source 1'), findsOneWidget);
    expect(find.text('Sample Streaming Source 2'), findsOneWidget);

    // Smart priority is on by default and disables manual drag handles.
    await tester.tap(
      find.byKey(const ValueKey<String>('priority-smart-switch')),
    );
    await tester.pumpAndSettle();

    final Rect slider = tester.getRect(
      find.byKey(const ValueKey<String>('priority-slider')),
    );
    await tester.tapAt(
      Offset(slider.left + slider.width * 0.9, slider.center.dy),
    );
    await tester.pumpAndSettle();
    expect(settings.getPref<int>('sources.priorityLimit', 10), greaterThan(10));

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_indicator_rounded).first),
    );
    await tester.pump();
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 140));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('sources.priority', ''),
      startsWith(repo.sources[1].id),
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Source health tests only installed repo sources',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final SourceLibrary library = SourceLibrary(settings);
    final SourceRepo repo = library.addRemoteRepo(
      'mangayomi',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _fakeRepo,
    );
    for (final SourceEntry source in repo.sources) {
      library.setSourceInstalled(source, true);
    }

    await tester.pumpWidget(testApp(const SourceHealthScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Sample Streaming Source 1'), findsOneWidget);
    expect(find.text('Sample Streaming Source 2'), findsOneWidget);
    expect(find.textContaining('3 sources tested'), findsOneWidget);
    expect(find.text('TMDB'), findsNothing);
    expect(find.text('AniList'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-health-run')),
    );
    await tester.pump();
    expect(find.textContaining('Testing 3 sources'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('3 sources tested'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Metadata settings are separate from source providers',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const MetadataSettingsScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('metadata-settings-screen')),
      findsOneWidget,
    );
    expect(find.text('MOVIE & TV'), findsOneWidget);
    expect(find.text('ANIME, MANGA & NOVEL'), findsOneWidget);
    expect(find.text('TMDB'), findsOneWidget);
    expect(find.text('AniList'), findsOneWidget);
    await tester.dragUntilVisible(
      find.textContaining('never supplies playback links'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('never supplies playback links'),
      findsOneWidget,
    );
    expect(find.text('Providers'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Settings opens Metadata and Sources as separate surfaces',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const SettingsScreen(), settings));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'metadata',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metadata').first);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('metadata-settings-screen')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Stremio addons start empty and add/remove locally',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const StremioAddonsScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('No addons installed'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('stremio-addon-url')),
      'https://example.com/manifest.json',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('stremio-install-addon')),
    );
    await tester.pumpAndSettle();

    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.textContaining('3 catalogues'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove addon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('No addons installed'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Language filter and per-source preferences persist',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final SourceLibrary library = SourceLibrary(settings);
    final SourceRepo repo = library.addRemoteRepo(
      'movexa',
      url: 'https://example.com/index.json',
      kind: SourceKind.streaming,
      draft: _fakeRepo,
    );
    library.setSourceInstalled(repo.sources.first, true);
    await tester.pumpWidget(
      testApp(
        const EcosystemSourcesScreen(ecosystemId: 'mangayomi'),
        settings,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('source-language-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Languages'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('source-language-Hindi')),
    );
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>('sources.languages.mangayomi', ''),
      'Hindi',
    );

    await tester.pumpWidget(
      testApp(
        const EcosystemSourcesScreen(ecosystemId: 'movexa'),
        settings,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        ValueKey<String>('source-filter-${repo.sources.first.id}'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Source preferences'), findsOneWidget);
    expect(find.text('Adult filter'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('source-pref-quality-720p')),
    );
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>(
        'sources.pref.${repo.sources.first.id}.quality',
        '',
      ),
      '720p',
    );

    await tester.tap(find.byKey(const ValueKey<String>('source-pref-reset')));
    await tester.pumpAndSettle();
    expect(
      settings.getPref<String>(
        'sources.pref.${repo.sources.first.id}.quality',
        'Auto',
      ),
      'Auto',
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Repository fetch failure is shown and nothing is stored',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    SourceRepoFetcher.loader = (String url) async =>
        throw const RemoteRepoException('Repository returned HTTP 404.');
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProvidersHubScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('provider-row-mangayomi')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('source-add-repo')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('add-repo-kind-streaming')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('source-repo-url')),
      'https://example.com/bad.json',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Could not add repository'), findsOneWidget);
    expect(find.text('Repository returned HTTP 404.'), findsOneWidget);
    expect(
      settings.getPref<String>('sources.custom.mangayomi', ''),
      isEmpty,
    );

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('CloudStream plugin metadata maps to source drafts', () {
    final RemoteRepoDraft draft = buildRemoteRepoFromPlugins(
      Uri.parse('https://example.com/repo.json'),
      <Object?>[
        <String, Object?>{
          'name': 'AniKoto',
          'internalName': 'AniKoto',
          'version': 7,
          'language': 'en',
          'tvTypes': <String>['Anime', 'AnimeMovie'],
          'iconUrl': 'https://example.com/anikoto.png',
          'authors': <String>['phisher98'],
          'status': 1,
        },
        <String, Object?>{
          'name': 'AllMovieLandProvider',
          'version': 27,
          'language': 'hi',
          'tvTypes': <String>['Movie', 'TvSeries', 'Cartoon'],
          'authors': <String>['Phisher98'],
          'status': 1,
        },
      ],
      name: 'Phisher Repo',
    );

    expect(draft.name, 'Phisher Repo');
    expect(draft.author, 'phisher98');
    expect(draft.sources.length, 2);
    expect(draft.sources.first.name, 'AniKoto');
    expect(draft.sources.first.version, 'v7');
    expect(draft.sources.first.language, 'en');
    expect(draft.sources.first.description, 'Anime / AnimeMovie');
    expect(draft.sources.first.iconUrl, 'https://example.com/anikoto.png');
    expect(draft.sources.last.version, 'v27');
  });

  test('Stremio manifest maps to one installable draft', () {
    final RemoteRepoDraft draft = buildRemoteRepoFromStremio(
      Uri.parse('https://example.com/manifest.json'),
      <String, dynamic>{
        'id': 'com.example.addon',
        'name': 'Example Addon',
        'version': '1.2.3',
        'types': <String>['movie', 'series'],
        'resources': <Object?>[
          <String, Object?>{'name': 'catalog'},
          'stream',
        ],
        'logo': 'https://example.com/logo.png',
      },
    );

    expect(draft.name, 'Example Addon');
    expect(draft.sources, hasLength(1));
    expect(draft.sources.single.version, 'v1.2.3');
    expect(draft.sources.single.language, 'all');
    expect(
        draft.sources.single.description, 'movie / series / catalog / stream');
  });
}
