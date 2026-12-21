import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/sources/ecosystem_sources_screen.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/source_host.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';

import 'test_harness.dart';

Future<HttpServer> _serve(
  Map<String, Object> routes, {
  List<String>? requests,
}) async {
  final HttpServer server =
      await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((HttpRequest request) async {
    final String path = request.uri.path;
    requests?.add(path);
    final Object? body = routes[path];
    if (body == null) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    request.response.headers.contentType = ContentType.json;
    request.response.write(body is String ? body : jsonEncode(body));
    await request.response.close();
  });
  addTearDown(() => server.close(force: true));
  return server;
}

RemoteRepoDraft _cloudDraft({List<RemoteSourceDraft>? sources}) =>
    RemoteRepoDraft(
      name: 'Example Repo',
      author: 'Local Tester',
      sources: sources ??
          const <RemoteSourceDraft>[
            RemoteSourceDraft(
              name: 'Alpha Stream',
              language: 'en',
              version: 'v1.0.0',
              pluginUrl: 'https://example.com/builds/alpha.cs3',
              fileHash: 'sha256-aaa',
              internalName: 'alpha',
            ),
            RemoteSourceDraft(
              name: 'Beta Stream',
              language: 'en',
              version: 'v1.2.0',
              pluginUrl: 'https://example.com/builds/beta.cs3',
              fileHash: 'sha256-bbb',
              internalName: 'beta',
            ),
          ],
    );

class _InstallCall {
  const _InstallCall({
    required this.url,
    required this.sha256,
    required this.name,
    required this.ecosystemId,
  });

  final String url;
  final String? sha256;
  final String? name;
  final String? ecosystemId;
}

void main() {
  tearDown(() {
    SourceHost.debugSupported = null;
    SourceHost.debugInstaller = null;
    SourceHost.debugUninstaller = null;
    SourceRepoFetcher.loader = fetchRemoteRepo;
  });

  group('CloudStream pluginLists fetch', () {
    // The Flutter test binding blocks real HttpClient traffic with HTTP 400.
    // These tests use a loopback HttpServer, so bypass that mock only here.
    HttpOverrides? savedHttpOverrides;
    setUp(() {
      savedHttpOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
    });
    tearDown(() {
      HttpOverrides.global = savedHttpOverrides;
    });

    test('relative list URLs and rows resolve against the declaring list',
        () async {
      final List<String> requests = <String>[];
      final HttpServer server = await _serve(
        <String, Object>{
          '/repo.json': <String, Object>{
            'name': 'Cloud Test Repo',
            'author': 'Repo Author',
            'pluginLists': <Object?>[
              'builds/plugins.json',
              '/extra/list.json',
              <String, Object?>{
                'plugins': <Object?>[
                  <String, Object?>{'name': 'Wrapped Row', 'url': 'wrapped.cs3'},
                ],
              },
              <Object?>[
                <String, Object?>{'name': 'Inline Row', 'url': 'inline-row.cs3'},
              ],
            ],
          },
          '/builds/plugins.json': <Object?>[
            <String, Object?>{
              'name': 'Alpha',
              'internalName': 'alpha',
              'url': 'alpha.cs3',
              'version': 2,
              'hash': 'sha256-aaa',
            },
            <String, Object?>{
              'name': 'Beta',
              'internalName': 'beta',
              'url': '../other/beta.cs3',
            },
            <String, Object?>{
              'name': 'Alpha Again',
              'internalName': 'alpha',
              'url': 'alpha.cs3',
            },
            <String, Object?>{
              'name': 'Absolute',
              'url': 'https://cdn.example.com/abs.cs3',
            },
          ],
          '/extra/list.json': <String, Object>{
            'plugins': <Object?>[
              <String, Object?>{
                'name': 'Gamma',
                'internalName': 'gamma',
                'url': 'gamma.cs3',
                'icon': 'icons/gamma.png',
              },
            ],
          },
        },
        requests: requests,
      );
      final String origin = 'http://127.0.0.1:${server.port}';

      final RemoteRepoDraft draft = await fetchRemoteRepo('$origin/repo.json');

      expect(draft.name, 'Cloud Test Repo');
      expect(draft.author, 'Repo Author');
      expect(
        requests,
        containsAll(<String>[
          '/repo.json',
          '/builds/plugins.json',
          '/extra/list.json',
        ]),
      );
      expect(
        draft.sources.map((RemoteSourceDraft source) => source.name).toList(),
        <String>[
          'Alpha',
          'Beta',
          'Absolute',
          'Gamma',
          'Wrapped Row',
          'Inline Row',
        ],
      );
      final RemoteSourceDraft alpha = draft.sources[0];
      expect(alpha.pluginUrl, '$origin/builds/alpha.cs3');
      expect(alpha.fileHash, 'sha256-aaa');
      expect(alpha.version, 'v2');
      expect(alpha.internalName, 'alpha');
      expect(draft.sources[1].pluginUrl, '$origin/other/beta.cs3');
      expect(draft.sources[2].pluginUrl, 'https://cdn.example.com/abs.cs3');
      final RemoteSourceDraft gamma = draft.sources[3];
      expect(gamma.pluginUrl, '$origin/extra/gamma.cs3');
      expect(gamma.iconUrl, '$origin/extra/icons/gamma.png');
      expect(draft.sources[4].pluginUrl, '$origin/wrapped.cs3');
      expect(draft.sources[5].pluginUrl, '$origin/inline-row.cs3');
    });

    test('a dead or malformed list does not hide the healthy lists',
        () async {
      final HttpServer server = await _serve(<String, Object>{
        '/repo.json': <String, Object>{
          'name': 'Partial Repo',
          'pluginLists': <Object?>[
            'missing.json',
            'not-a-list.json',
            'good.json',
          ],
        },
        '/not-a-list.json': <String, Object>{'hello': 'world'},
        '/good.json': <Object?>[
          <String, Object?>{'name': 'Healthy', 'url': 'healthy.cs3'},
        ],
      });
      final String origin = 'http://127.0.0.1:${server.port}';

      final RemoteRepoDraft draft = await fetchRemoteRepo('$origin/repo.json');

      expect(draft.name, 'Partial Repo');
      expect(draft.sources.single.name, 'Healthy');
      expect(draft.sources.single.pluginUrl, '$origin/healthy.cs3');
    });

    test('all dead lists surface the underlying repository error', () async {
      final HttpServer server = await _serve(<String, Object>{
        '/repo.json': <String, Object>{
          'pluginLists': <Object?>['missing.json'],
        },
      });

      await expectLater(
        fetchRemoteRepo('http://127.0.0.1:${server.port}/repo.json'),
        throwsA(
          isA<RemoteRepoException>().having(
            (RemoteRepoException error) => error.message,
            'message',
            contains('404'),
          ),
        ),
      );
    });

    test('more than five plugin lists are all fetched', () async {
      final List<String> requests = <String>[];
      final Map<String, Object> routes = <String, Object>{};
      final List<String> lists = <String>[];
      for (int index = 0; index < 8; index++) {
        lists.add('list-$index.json');
        routes['/list-$index.json'] = <Object?>[
          <String, Object?>{
            'name': 'Source $index',
            'internalName': 'source-$index',
            'url': 'file-$index.cs3',
          },
        ];
      }
      routes['/repo.json'] = <String, Object>{
        'name': 'Big Repo',
        'pluginLists': lists,
      };
      final HttpServer server = await _serve(routes, requests: requests);
      final String origin = 'http://127.0.0.1:${server.port}';

      final RemoteRepoDraft draft = await fetchRemoteRepo('$origin/repo.json');

      expect(draft.sources, hasLength(8));
      for (int index = 0; index < 8; index++) {
        expect(
          requests,
          contains('/list-$index.json'),
        );
        expect(
          draft.sources[index].pluginUrl,
          '$origin/file-$index.cs3',
        );
      }
    });
  });

  group('SourceHost routing under tests', () {
    test('explicit non-MOVEXA ecosystems never fall through to MOVEXA', () async {
      if (Platform.isAndroid) return;
      Matcher hostOnly(String label) => throwsA(
            isA<UnsupportedError>().having(
              (UnsupportedError error) => error.message,
              'message',
              contains(label),
            ),
          );

      await expectLater(
        SourceHost.install(
          url: 'https://example.com/plugins/AllNovel.js',
          ecosystemId: 'lnreader',
        ),
        hostOnly('LNReader novel sources'),
      );
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/plugins/source.js',
          ecosystemId: 'mangayomi',
        ),
        hostOnly('Mangayomi sources'),
      );
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/plugins/plugin.js',
          ecosystemId: 'cloudstream',
        ),
        hostOnly('Source extensions'),
      );
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/providers/anikoto.js',
          ecosystemId: 'movexa',
        ),
        hostOnly('MOVEXA providers'),
      );
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/providers/anikoto.js',
        ),
        hostOnly('MOVEXA providers'),
      );
    });

    test('debug seams override support, install and uninstall', () async {
      expect(SourceHost.supported, Platform.isAndroid);
      SourceHost.debugSupported = true;
      expect(SourceHost.supported, isTrue);
      SourceHost.debugSupported = false;
      expect(SourceHost.supported, isFalse);

      final List<_InstallCall> installs = <_InstallCall>[];
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs.add(
          _InstallCall(
            url: url,
            sha256: sha256,
            name: name,
            ecosystemId: ecosystemId,
          ),
        );
        return const <ExtensionProvider>[
          ExtensionProvider(
            name: 'lnreader:allnovel',
            pluginPath: '/data/lnreader/allnovel.js',
          ),
        ];
      };
      final List<ExtensionProvider> providers = await SourceHost.install(
        url: 'https://example.com/AllNovel.js',
        sha256: 'sha256-1',
        name: 'AllNovel',
        ecosystemId: 'lnreader',
      );
      expect(providers.single.pluginPath, '/data/lnreader/allnovel.js');
      expect(installs.single.url, 'https://example.com/AllNovel.js');
      expect(installs.single.sha256, 'sha256-1');
      expect(installs.single.name, 'AllNovel');
      expect(installs.single.ecosystemId, 'lnreader');

      final List<String> uninstalled = <String>[];
      SourceHost.debugUninstaller = (String path) async {
        uninstalled.add(path);
      };
      await SourceHost.uninstall('/data/lnreader/allnovel.js');
      expect(uninstalled, <String>['/data/lnreader/allnovel.js']);
    });
  });

  group('EcosystemSourcesScreen install flow', () {
    testWidgets('cloudstream install downloads the matched plugin URL',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = _cloudDraft();
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      final List<_InstallCall> installs = <_InstallCall>[];
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = true;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs.add(
          _InstallCall(
            url: url,
            sha256: sha256,
            name: name,
            ecosystemId: ecosystemId,
          ),
        );
        return <ExtensionProvider>[
          ExtensionProvider(
            name: 'cloudstream:alpha',
            pluginPath: '/data/cloudstream/alpha.cs3',
          ),
          const ExtensionProvider(
            name: 'cloudstream:alpha.secondary',
            pluginPath: '/data/cloudstream/alpha2.cs3',
          ),
        ];
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();

      final SourceEntry alpha = repo.sources.first;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${alpha.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs, hasLength(1));
      expect(installs.single.url, 'https://example.com/builds/alpha.cs3');
      expect(installs.single.sha256, 'sha256-aaa');
      expect(installs.single.name, 'alpha');
      expect(installs.single.ecosystemId, 'cloudstream');
      expect(library.sourceInstalled(alpha), isTrue);
      expect(
        library.extensionPath(alpha),
        '/data/cloudstream/alpha.cs3',
      );
      expect(
        find.text('Installed Alpha Stream · 2 providers'),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey<String>('source-installed-${alpha.id}')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('MOVEXA install reports the JavaScript provider is ready',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = RemoteRepoDraft(
        name: 'MOVEXA Providers',
        author: 'MOVEXA',
        sources: const <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'Anikoto',
            language: 'en',
            version: 'v1.0.0',
            pluginUrl: 'https://example.com/providers/anikoto.js',
            fileHash: 'sha256-ani',
            internalName: 'anikoto',
          ),
        ],
      );
      final SourceRepo repo = library.addRemoteRepo(
        'movexa',
        url: 'https://example.com/index.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      final List<_InstallCall> installs = <_InstallCall>[];
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = true;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs.add(
          _InstallCall(
            url: url,
            sha256: sha256,
            name: name,
            ecosystemId: ecosystemId,
          ),
        );
        return const <ExtensionProvider>[
          ExtensionProvider(
            name: 'movexa:anikoto',
            pluginPath: '/data/movexa/providers/anikoto.js',
          ),
        ];
      };

      await tester.pumpWidget(
        testApp(
          const EcosystemSourcesScreen(ecosystemId: 'movexa'),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry source = repo.sources.single;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${source.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs.single.ecosystemId, 'movexa');
      expect(installs.single.url, 'https://example.com/providers/anikoto.js');
      expect(library.sourceInstalled(source), isTrue);
      expect(
        library.extensionPath(source),
        '/data/movexa/providers/anikoto.js',
      );
      expect(
        find.text('Installed Anikoto · JavaScript provider ready'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Mihon and Aniyomi installs show their own ready toast',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      for (final ({String ecosystemId, String toast, String kind})
          fixture in <({String ecosystemId, String toast, String kind})>[
        (
          ecosystemId: 'mihon',
          toast: 'Installed MangaDex · Mihon source ready',
          kind: 'mihon',
        ),
        (
          ecosystemId: 'aniyomi',
          toast: 'Installed MangaDex · Aniyomi source ready',
          kind: 'aniyomi',
        ),
      ]) {
        final AppSettingsController settings = await testSettings();
        final SourceLibrary library = SourceLibrary(settings);
        final RemoteRepoDraft draft = RemoteRepoDraft(
          name: '${fixture.ecosystemId} repo',
          author: 'Local Tester',
          sources: const <RemoteSourceDraft>[
            RemoteSourceDraft(
              name: 'MangaDex',
              language: 'en',
              version: 'v1.0.0',
              pluginUrl: 'https://example.com/ext.apk',
              fileHash: 'sha256-apk',
              internalName: 'ext',
            ),
          ],
        );
        final SourceRepo repo = library.addRemoteRepo(
          fixture.ecosystemId,
          url: 'https://example.com/index.min.json',
          kind: fixture.ecosystemId == 'mihon'
              ? SourceKind.manga
              : SourceKind.streaming,
          draft: draft,
        );
        final List<_InstallCall> installs = <_InstallCall>[];
        SourceRepoFetcher.loader = (String url) async => draft;
        SourceHost.debugSupported = true;
        SourceHost.debugInstaller = ({
          required String url,
          String? sha256,
          String? name,
          String? ecosystemId,
        }) async {
          installs.add(
            _InstallCall(
              url: url,
              sha256: sha256,
              name: name,
              ecosystemId: ecosystemId,
            ),
          );
          return const <ExtensionProvider>[
            ExtensionProvider(
              name: 'ext:provider',
              pluginPath: '/data/extensions/ext.apk',
            ),
          ];
        };

        await tester.pumpWidget(
          testApp(
            EcosystemSourcesScreen(ecosystemId: fixture.ecosystemId),
            settings,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('source-tab-repositories')),
        );
        await tester.pumpAndSettle();
        final SourceEntry source = repo.sources.single;
        final Finder installButton =
            find.byKey(ValueKey<String>('source-install-${source.id}'));
        await tester.ensureVisible(installButton);
        await tester.pumpAndSettle();
        await tester.tap(installButton);
        await tester.pumpAndSettle();

        expect(installs.single.ecosystemId, fixture.ecosystemId);
        expect(library.sourceInstalled(source), isTrue);
        expect(find.text(fixture.toast), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('install refreshes the manifest and uses the fresh URL/hash',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft stale = _cloudDraft();
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: stale,
      );
      final RemoteRepoDraft fresh = _cloudDraft(
        sources: const <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'Alpha Stream',
            language: 'en',
            version: 'v1.1.0',
            pluginUrl: 'https://example.com/builds/alpha-v2.cs3',
            fileHash: 'sha256-new',
            internalName: 'alpha',
          ),
        ],
      );
      final List<_InstallCall> installs = <_InstallCall>[];
      SourceRepoFetcher.loader = (String url) async => fresh;
      SourceHost.debugSupported = true;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs.add(
          _InstallCall(
            url: url,
            sha256: sha256,
            name: name,
            ecosystemId: ecosystemId,
          ),
        );
        return const <ExtensionProvider>[
          ExtensionProvider(
            name: 'cloudstream:alpha',
            pluginPath: '/data/cloudstream/alpha-v2.cs3',
          ),
        ];
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry alpha = repo.sources.first;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${alpha.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs.single.url, 'https://example.com/builds/alpha-v2.cs3');
      expect(installs.single.sha256, 'sha256-new');
      expect(
        find.text('Installed Alpha Stream · 1 provider'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('failed installs explain why and stay uninstalled',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = _cloudDraft();
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = true;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        throw Exception('checksum mismatch');
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry alpha = repo.sources.first;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${alpha.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(library.sourceInstalled(alpha), isFalse);
      expect(library.extensionPath(alpha), isNull);
      expect(
        find.text(
          'Could not install Alpha Stream: Exception: checksum mismatch '
          'Refresh the repository and try again.',
        ),
        findsOneWidget,
      );

      // A generic failure keeps its own message without the checksum hint.
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        throw StateError('disk full');
      };
      await tester.tap(installButton);
      await tester.pumpAndSettle();
      expect(
        find.text('Could not install Alpha Stream: Bad state: disk full'),
        findsOneWidget,
      );
      expect(find.textContaining('Refresh the repository and try again.'),
          findsNothing);

      // No provider registered: do not mark the source installed.
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async =>
          const <ExtensionProvider>[];
      await tester.tap(installButton);
      await tester.pumpAndSettle();
      expect(
        find.text('Alpha Stream did not register a provider'),
        findsOneWidget,
      );
      expect(library.sourceInstalled(alpha), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('missing plugin file and lookup failure are explained',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = _cloudDraft(
        sources: const <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'No File Stream',
            language: 'en',
            version: 'v1.0.0',
            internalName: 'no-file',
          ),
        ],
      );
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = true;
      int installs = 0;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs++;
        return const <ExtensionProvider>[];
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry source = repo.sources.single;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${source.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs, 0);
      expect(library.sourceInstalled(source), isFalse);
      expect(
        find.text(
          'Could not install No File Stream: its repository did not publish '
          'an extension file. Refresh the repository and try again.',
        ),
        findsOneWidget,
      );

      // A refresh failure is surfaced instead of a vague missing-file note.
      SourceRepoFetcher.loader = (String url) async {
        throw const RemoteRepoException('Repository returned HTTP 404.');
      };
      await tester.tap(installButton);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Could not install No File Stream: Repository returned HTTP 404.',
        ),
        findsOneWidget,
      );
      expect(installs, 0);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('unsupported hosts explain the file needs Android',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = _cloudDraft();
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = false;
      int installs = 0;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs++;
        return const <ExtensionProvider>[];
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry alpha = repo.sources.first;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${alpha.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs, 0);
      expect(library.sourceInstalled(alpha), isFalse);
      expect(
        find.text(
          'Could not install Alpha Stream: extensions run on Android only.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a MOVEXA provider on an unsupported host explains Android',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = RemoteRepoDraft(
        name: 'MOVEXA Providers',
        author: 'MOVEXA',
        sources: const <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'Anikoto',
            language: 'en',
            version: 'v1.0.0',
            pluginUrl: 'https://example.com/providers/anikoto.js',
            internalName: 'anikoto',
          ),
        ],
      );
      final SourceRepo repo = library.addRemoteRepo(
        'movexa',
        url: 'https://example.com/index.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = false;

      await tester.pumpWidget(
        testApp(
          const EcosystemSourcesScreen(ecosystemId: 'movexa'),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry source = repo.sources.single;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${source.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(library.sourceInstalled(source), isFalse);
      expect(
        find.text(
          'Could not install Anikoto: the MOVEXA provider runtime runs on '
          'Android only.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('LNReader install downloads the matched plugin URL',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = RemoteRepoDraft(
        name: 'LNReader plugins',
        author: 'LNReader',
        sources: const <RemoteSourceDraft>[
          RemoteSourceDraft(
            name: 'AllNovel',
            language: 'English',
            version: 'v2.4.1',
            pluginUrl: 'https://example.com/plugins/AllNovel.js',
            internalName: 'allnovel',
          ),
        ],
      );
      final SourceRepo repo = library.addRemoteRepo(
        'lnreader',
        url: 'https://example.com/plugins.min.json',
        kind: SourceKind.novel,
        draft: draft,
      );
      final List<_InstallCall> installs = <_InstallCall>[];
      SourceRepoFetcher.loader = (String url) async => draft;
      SourceHost.debugSupported = true;
      SourceHost.debugInstaller = ({
        required String url,
        String? sha256,
        String? name,
        String? ecosystemId,
      }) async {
        installs.add(
          _InstallCall(
            url: url,
            sha256: sha256,
            name: name,
            ecosystemId: ecosystemId,
          ),
        );
        return const <ExtensionProvider>[
          ExtensionProvider(
            name: 'lnr:allnovel',
            pluginPath: '/data/lnreader/plugins/allnovel.js',
          ),
        ];
      };

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'lnreader'),
            settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('source-tab-repositories')),
      );
      await tester.pumpAndSettle();
      final SourceEntry source = repo.sources.single;
      final Finder installButton =
          find.byKey(ValueKey<String>('source-install-${source.id}'));
      await tester.ensureVisible(installButton);
      await tester.pumpAndSettle();
      await tester.tap(installButton);
      await tester.pumpAndSettle();

      expect(installs, hasLength(1));
      expect(installs.single.url, 'https://example.com/plugins/AllNovel.js');
      expect(installs.single.name, 'allnovel');
      expect(installs.single.ecosystemId, 'lnreader');
      expect(library.sourceInstalled(source), isTrue);
      expect(
        library.extensionPath(source),
        '/data/lnreader/plugins/allnovel.js',
      );
      expect(library.extensionProvider(source), 'lnr:allnovel');
      expect(
        find.text('Installed AllNovel · LNReader novel source ready'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('removing a repository uninstalls its extension files',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final SourceLibrary library = SourceLibrary(settings);
      final RemoteRepoDraft draft = _cloudDraft();
      final SourceRepo repo = library.addRemoteRepo(
        'cloudstream',
        url: 'https://example.com/repo.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      final List<String> uninstalled = <String>[];
      SourceHost.debugSupported = true;
      SourceHost.debugUninstaller = (String path) async {
        uninstalled.add(path);
      };
      for (int index = 0; index < repo.sources.length; index++) {
        final SourceEntry source = repo.sources[index];
        library
          ..recordExtensionInstall(
            source,
            provider: 'cloudstream:provider-$index',
            path: '/data/cloudstream/plugin-$index.cs3',
          )
          ..setSourceInstalled(source, true);
      }

      await tester.pumpWidget(
        testApp(const EcosystemSourcesScreen(ecosystemId: 'cloudstream'),
            settings),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ValueKey<String>('repo-menu-${repo.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove repository'));
      await tester.pumpAndSettle();
      expect(find.text('Remove repository?'), findsOneWidget);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(
        uninstalled,
        <String>[
          '/data/cloudstream/plugin-0.cs3',
          '/data/cloudstream/plugin-1.cs3',
        ],
      );
      expect(library.repoById(repo.id), isNull);
      for (final SourceEntry source in repo.sources) {
        expect(library.sourceInstalled(source), isFalse);
        expect(library.extensionPath(source), isNull);
      }
      expect(find.text('Repository removed'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
