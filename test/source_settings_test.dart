import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/settings/metadata_settings_screen.dart';
import 'package:movexa/features/settings/settings_screen.dart';
import 'package:movexa/features/sources/ecosystem_sources_screen.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/providers_hub_screen.dart';
import 'package:movexa/features/sources/source_browse_screen.dart';
import 'package:movexa/features/sources/source_health_screen.dart';
import 'package:movexa/features/sources/source_host.dart';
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
      pluginUrl: 'https://example.com/sources/sample-1.js',
      internalName: 'sample-1',
    ),
    RemoteSourceDraft(
      name: 'Sample Streaming Source 2',
      language: 'en',
      version: 'v1.0.0',
      description: 'Local preview · no remote code',
      pluginUrl: 'https://example.com/sources/sample-2.js',
      internalName: 'sample-2',
    ),
    RemoteSourceDraft(
      name: 'Sample Streaming Source 3',
      language: 'en',
      version: 'v1.0.0',
      description: 'Local preview · no remote code',
      pluginUrl: 'https://example.com/sources/sample-3.js',
      internalName: 'sample-3',
    ),
  ],
);

void main() {
  setUp(() {
    SourceRepoFetcher.loader = (String url) async => _fakeRepo;
  });

  tearDown(() {
    SourceRepoFetcher.loader = fetchRemoteRepo;
    debugRepoBytesLoader = null;
    SourceHost.debugSupported = null;
    SourceHost.debugInstaller = null;
    SourceHost.debugManifestInstaller = null;
    SourceHost.debugUninstaller = null;
    SourceHost.debugPagesLoader = null;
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

  testWidgets('Installed sources open the browser when no path is recorded',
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
    final SourceEntry source = repo.sources.first;
    // Older installs marked sources installed without downloading the plugin,
    // so there is no recorded extension path yet.
    library.setSourceInstalled(source, true);
    expect(source.preview, isFalse);
    expect(library.extensionPath(source) ?? '', isEmpty);

    await tester.pumpWidget(testApp(const SourcesScreen(), settings));
    await tester.pumpAndSettle();
    final Finder row =
        find.byKey(ValueKey<String>('sources-installed-${source.id}'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.byType(SourceBrowseScreen), findsOneWidget);
    expect(find.text('Source preferences'), findsNothing);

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

    final List<String> installedUrls = <String>[];
    SourceHost.debugSupported = true;
    SourceHost.debugInstaller = ({
      required String url,
      String? sha256,
      String? name,
      String? ecosystemId,
    }) async {
      installedUrls.add(url);
      return const <ExtensionProvider>[
        ExtensionProvider(
          name: 'mg:test:0:1:1',
          pluginPath: '/data/mangayomi/sources/sample-1.source',
        ),
      ];
    };
    await tester.ensureVisible(find.text('Install').first);
    await tester.tap(find.text('Install').first);
    await tester.pumpAndSettle();
    expect(installedUrls, <String>['https://example.com/sources/sample-1.js']);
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

  test('Mihon index.json maps extensionList rows and nested resources', () {
    final Uri uri = Uri.parse(
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json',
    );
    final RemoteRepoDraft draft = buildRemoteRepoFromMihon(
      uri,
      <String, dynamic>{
        'name': 'Keiyoushi',
        'contact': <String, dynamic>{
          'website': 'https://keiyoushi.github.io',
        },
        'extensionList': <String, dynamic>{
          'extensions': <Object?>[
            <String, Object?>{
              'name': 'MangaDex',
              'packageName': 'eu.kanade.tachiyomi.extension.all.mangadex',
              'resources': <String, Object?>{
                'apkUrl': 'https://example.com/tachiyomi-all.mangadex.apk',
                'iconUrl': 'https://example.com/mangadex.png',
                'jarUrl': 'https://example.com/tachiyomi-all.mangadex.jar',
              },
              'versionName': '1.6.7',
              'contentWarning': 'CONTENT_WARNING_MIXED',
              'sources': <Object?>[
                <String, Object?>{
                  'name': 'MangaDex',
                  'language': 'all',
                  'homeUrl': 'https://mangadex.org',
                },
                <String, Object?>{
                  'name': 'MangaDex',
                  'language': 'en',
                  'homeUrl': 'https://mangadex.org',
                },
              ],
            },
            <String, Object?>{
              'name': 'Adult Source',
              'packageName': 'eu.kanade.tachiyomi.extension.all.adult',
              'resources': <String, Object?>{
                'apkUrl': 'https://example.com/adult.apk',
              },
              'versionName': '2.0.0',
              'contentWarning': 'CONTENT_WARNING_NSFW',
              'sources': <Object?>[
                <String, Object?>{
                  'name': 'Adult Source',
                  'language': 'es',
                  'homeUrl': 'https://example.com/adult',
                },
              ],
            },
          ],
        },
      },
    );

    expect(draft.name, 'Keiyoushi');
    expect(draft.author, 'keiyoushi.github.io');
    expect(draft.sources, hasLength(2));
    final RemoteSourceDraft mangadex = draft.sources.first;
    expect(mangadex.name, 'MangaDex');
    expect(mangadex.language, 'en');
    expect(mangadex.version, 'v1.6.7');
    expect(mangadex.description, 'Mixed content');
    expect(mangadex.domain, 'mangadex.org');
    expect(mangadex.iconUrl, 'https://example.com/mangadex.png');
    expect(
      mangadex.pluginUrl,
      'https://example.com/tachiyomi-all.mangadex.apk',
    );
    expect(
      mangadex.internalName,
      'eu.kanade.tachiyomi.extension.all.mangadex',
    );
    expect(mangadex.nsfw, isFalse);
    expect(draft.sources.last.nsfw, isTrue);
  });

  test('legacy Mihon index.min rows resolve pkg and relative APK paths', () {
    final Uri uri = Uri.parse(
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.min.json',
    );
    final RemoteRepoDraft draft = buildRemoteRepoFromPlugins(
      uri,
      <Object?>[
        <String, Object?>{
          'name': 'MangaDex',
          'pkg': 'eu.kanade.tachiyomi.extension.all.mangadex',
          'apk': 'tachiyomi-all.mangadex-v1.6.7.apk',
          'lang': 'en',
          'version': '1.6.7',
          'nsfw': 0,
        },
      ],
    );

    final RemoteSourceDraft mangadex = draft.sources.single;
    expect(
      mangadex.pluginUrl,
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/'
      'tachiyomi-all.mangadex-v1.6.7.apk',
    );
    expect(
      mangadex.internalName,
      'eu.kanade.tachiyomi.extension.all.mangadex',
    );
  });

  test('Aniyomi index lists bare APK names under the apk directory', () {
    final Uri uri = Uri.parse(
      'https://raw.githubusercontent.com/aniyomiorg/aniyomi-extensions/repo/'
      'index.min.json',
    );
    final RemoteRepoDraft draft = buildRemoteRepoFromPlugins(
      uri,
      <Object?>[
        <String, Object?>{
          'name': 'Aniyomi: Google Drive',
          'pkg': 'eu.kanade.tachiyomi.animeextension.all.googledrive',
          'apk': 'aniyomi-all.googledrive-v14.15.apk',
          'lang': 'all',
          'version': '14.15',
          'nsfw': 0,
        },
      ],
    );

    final RemoteSourceDraft source = draft.sources.single;
    expect(
      source.pluginUrl,
      'https://raw.githubusercontent.com/aniyomiorg/aniyomi-extensions/repo/'
      'apk/aniyomi-all.googledrive-v14.15.apk',
    );
    expect(source.internalName, contains('animeextension'));
  });

  test('LNReader plugins array maps site, language and JS plugin URL', () {
    final Uri uri = Uri.parse(
      'https://raw.githubusercontent.com/lnreader/lnreader-plugins/plugins/'
      'v3.0.0/.dist/plugins.min.json',
    );
    final RemoteRepoDraft draft = buildRemoteRepoFromPlugins(
      uri,
      <Object?>[
        <String, Object?>{
          'id': 'allnovel',
          'name': 'AllNovel',
          'site': 'https://novelfull.com/',
          'lang': 'English',
          'version': '2.4.1',
          'url': 'https://raw.githubusercontent.com/lnreader/lnreader-plugins/'
              'plugins/v3.0.0/.js/src/plugins/english/AllNovel.js',
          'iconUrl': 'https://example.com/allnovel.png',
        },
      ],
    );

    expect(draft.name, 'LNReader plugins');
    expect(draft.author, 'LNReader plugins');
    final RemoteSourceDraft source = draft.sources.single;
    expect(source.name, 'AllNovel');
    expect(source.language, 'English');
    expect(source.version, 'v2.4.1');
    expect(source.domain, 'novelfull.com');
    expect(source.description, 'novelfull.com');
    expect(source.iconUrl, 'https://example.com/allnovel.png');
    expect(source.pluginUrl, contains('AllNovel.js'));
  });

  testWidgets('Mihon add-repo dialog pre-fills the Keiyoushi index URL',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const EcosystemSourcesScreen(ecosystemId: 'mihon'), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();

    expect(find.text('Add Mihon repo'), findsWidgets);
    final TextField field = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('source-repo-url')),
    );
    expect(
      field.controller?.text,
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json',
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('LNReader add-repo dialog pre-fills the plugins.min.json URL',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const EcosystemSourcesScreen(ecosystemId: 'lnreader'), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();

    expect(find.text('Add LNReader repo'), findsOneWidget);
    final TextField field = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('source-repo-url')),
    );
    expect(
      field.controller?.text,
      'https://raw.githubusercontent.com/lnreader/lnreader-plugins/plugins/'
      'v3.0.0/.dist/plugins.min.json',
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Large repositories render a capped first page with show all',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    SourceRepoFetcher.loader = (String url) async => RemoteRepoDraft(
          name: 'Large repo',
          author: 'Test',
          sources: <RemoteSourceDraft>[
            for (int index = 1; index <= 30; index++)
              RemoteSourceDraft(
                name: 'Manga Source $index',
                language: 'en',
                version: 'v1.0.0',
                description: 'mangadex.org',
              ),
          ],
        );
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(const EcosystemSourcesScreen(ecosystemId: 'mihon'), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('source-add-repo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Large repo'), findsOneWidget);
    expect(find.text('Manga Source 24'), findsOneWidget);
    expect(find.text('Manga Source 25'), findsNothing);
    expect(find.text('Show all 30 sources'), findsOneWidget);

    await tester.ensureVisible(find.text('Show all 30 sources'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show all 30 sources'));
    await tester.pumpAndSettle();
    expect(find.text('Manga Source 30'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('legacy repository mirrors', () {
    const String keiyoushiUrl =
        'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json';
    const String yuzonoAnimeUrl =
        'https://raw.githubusercontent.com/yuzono/anime-repo/repo/index.min.json';

    Uint8List utf8Bytes(Object payload) =>
        Uint8List.fromList(utf8.encode(jsonEncode(payload)));

    final List<Map<String, Object?>> yuzonoRetiredMin = <Map<String, Object?>>[
      <String, Object?>{
        'name': 'Outdated App',
        'pkg': 'eu.kanade.tachiyomi.extension.all.keiyoushi',
        'apk': 'tachiyomi-all.keiyoushi-v1.4.1.apk',
        'lang': 'all',
        'version': '1.4.1',
        'sources': <Object?>[
          <String, Object?>{
            'name': 'Outdated App',
            'lang': 'all',
            'id': '1',
            'baseUrl': 'https://keiyoushi.github.io',
          },
        ],
      },
      <String, Object?>{
        'name': 'Update to Mihon 0.20.1+',
        'pkg': 'eu.kanade.tachiyomi.extension.all.mihon',
        'apk': 'tachiyomi-all.mihon-v1.4.1.apk',
        'lang': 'all',
        'version': '1.4.1',
        'sources': <Object?>[
          <String, Object?>{
            'name': 'Update to Mihon 0.20.1+',
            'lang': 'all',
            'id': '1',
            'baseUrl': 'https://mihon.app',
          },
        ],
      },
    ];

    final Map<String, Object?> yuzonoRetiredJson = <String, Object?>{
      'name': 'Yūzōnō',
      'extensionList': <String, Object?>{
        'extensions': <Object?>[
          <String, Object?>{
            'name': 'Please migrate to Keiyoushi',
            'packageName': 'eu.kanade.tachiyomi.extension.all.keiyoushi',
            'resources': <String, Object?>{
              'apkUrl': 'https://github.com/keiyoushi/extensions/',
            },
            'versionName': '1.6.1',
            'sources': <Object?>[
              <String, Object?>{
                'id': '0',
                'name': 'Please migrate to Keiyoushi',
                'language': 'all',
                'homeUrl': 'https://keiyoushi.github.io',
              },
            ],
          },
        ],
      },
    };

    final Map<String, Object?> keiyoushiJson = <String, Object?>{
      'name': 'Keiyoushi',
      'extensionList': <String, Object?>{
        'extensions': <Object?>[
          <String, Object?>{
            'name': 'MangaDex',
            'packageName': 'eu.kanade.tachiyomi.extension.all.mangadex',
            'resources': <String, Object?>{
              'apkUrl': 'https://example.com/tachiyomi-all.mangadex.apk',
            },
            'versionName': '1.6.7',
            'sources': <Object?>[
              <String, Object?>{
                'name': 'MangaDex',
                'language': 'en',
                'homeUrl': 'https://mangadex.org',
              },
            ],
          },
        ],
      },
    };

    test('all three retired Yuzono manga indexes resolve to Keiyoushi', () async {
      final List<String> requested = <String>[];
      debugRepoBytesLoader = (Uri uri) async {
        requested.add(uri.toString());
        if (uri.toString() == keiyoushiUrl) {
          return utf8Bytes(keiyoushiJson);
        }
        final String path = uri.path.toLowerCase();
        if (path.endsWith('/index.json')) {
          return utf8Bytes(yuzonoRetiredJson);
        }
        if (path.endsWith('/index.min.json')) {
          return utf8Bytes(yuzonoRetiredMin);
        }
        throw const RemoteRepoException(
          'Repository returned HTTP 404.',
          statusCode: 404,
        );
      };

      for (final String url in <String>[
        'https://github.com/yuzono/manga-repo/raw/repo/index.pb',
        'https://raw.githubusercontent.com/yuzono/manga-repo/repo/index.json',
        'https://raw.githubusercontent.com/yuzono/manga-repo/repo/index.min.json',
      ]) {
        final RemoteRepoDraft draft = await fetchRemoteRepo(url);
        expect(draft.name, 'Yuzono (Keiyoushi)', reason: url);
        expect(draft.author, 'Keiyoushi', reason: url);
        expect(draft.sources, hasLength(1), reason: url);
        expect(draft.sources.single.name, 'MangaDex', reason: url);
        expect(
          draft.sources.single.pluginUrl,
          'https://example.com/tachiyomi-all.mangadex.apk',
          reason: url,
        );
      }
      expect(requested, contains(keiyoushiUrl));
    });

    test('retired minima detection covers the Update to Mihon row', () {
      expect(
        () => buildRemoteRepoFromPlugins(
          Uri.parse('https://example.com/repo/index.min.json'),
          yuzonoRetiredMin,
        ),
        throwsA(
          isA<RemoteRepoException>().having(
            (RemoteRepoException error) => error.message,
            'message',
            contains('retired upstream'),
          ),
        ),
      );
      expect(
        () => buildRemoteRepoFromPlugins(
          Uri.parse('https://example.com/repo/index.min.json'),
          <Object?>[yuzonoRetiredMin.last],
        ),
        throwsA(
          isA<RemoteRepoException>().having(
            (RemoteRepoException error) => error.message,
            'message',
            contains('retired upstream'),
          ),
        ),
      );
    });

    test('a live Yuzono manga payload is still preferred over the mirror',
        () async {
      final List<String> requested = <String>[];
      debugRepoBytesLoader = (Uri uri) async {
        requested.add(uri.toString());
        if (uri.toString() == keiyoushiUrl) {
          return utf8Bytes(keiyoushiJson);
        }
        return utf8Bytes(<Object?>[
          <String, Object?>{
            'name': 'Live Manga Source',
            'pkg': 'eu.kanade.tachiyomi.extension.en.live',
            'apk': 'tachiyomi-en.live-v1.0.apk',
            'lang': 'en',
            'version': '1.0',
            'sources': <Object?>[
              <String, Object?>{
                'name': 'Live Manga Source',
                'lang': 'en',
                'id': '1',
                'baseUrl': 'https://live.example',
              },
            ],
          },
        ]);
      };
      final RemoteRepoDraft draft = await fetchRemoteRepo(
        'https://raw.githubusercontent.com/yuzono/manga-repo/repo/index.min.json',
      );
      expect(draft.sources.single.name, 'Live Manga Source');
      expect(requested, isNot(contains(keiyoushiUrl)));
    });

    test('Kohi-den URL serves the Yuzono anime mirror directly', () async {
      final List<String> requested = <String>[];
      debugRepoBytesLoader = (Uri uri) async {
        requested.add(uri.toString());
        if (uri.toString() == yuzonoAnimeUrl) {
          return utf8Bytes(<Object?>[
            <String, Object?>{
              'name': 'Aniyomi: AnimeOnsen',
              'pkg': 'eu.kanade.tachiyomi.animeextension.all.animeonsen',
              'apk': 'aniyomi-all.animeonsen-v16.12.apk',
              'lang': 'all',
              'version': '16.12',
              'sources': <Object?>[
                <String, Object?>{
                  'name': 'AnimeOnsen',
                  'lang': 'all',
                  'id': '1',
                  'baseUrl': 'https://www.animeonsen.xyz',
                },
              ],
            },
          ]);
        }
        throw StateError('unexpected request: $uri');
      };

      final RemoteRepoDraft draft = await fetchRemoteRepo(
        'https://kohiden.xyz/Kohi-den/extensions/raw/branch/main/index.min.json',
      );
      expect(requested, <String>[yuzonoAnimeUrl]);
      expect(draft.name, 'Kohi-den (Yuzono)');
      expect(draft.author, 'Yuzono');
      expect(draft.sources.single.name, 'Aniyomi: AnimeOnsen');
      expect(draft.sources.single.kind, SourceKind.streaming);
      expect(
        draft.sources.single.pluginUrl,
        'https://raw.githubusercontent.com/yuzono/anime-repo/repo/apk/'
        'aniyomi-all.animeonsen-v16.12.apk',
      );
    });
  });
}
