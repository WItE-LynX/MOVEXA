import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/movexa_host.dart';
import 'package:movexa/features/sources/movexa_js_bootstrap.dart';
import 'package:movexa/features/sources/source_host.dart';
import 'package:movexa/features/sources/source_library.dart';
import 'package:movexa/features/sources/source_models.dart';
import 'package:movexa/features/sources/source_network.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _sampleManifest() => <String, dynamic>{
      'schema': 'movexa-providers',
      'providerRuntime': 'movexa-js',
      'name': 'MOVEXA Providers',
      'author': 'WItE-LynX',
      'version': '1.0.0',
      'sources': <Object?>[
        <String, Object?>{
          'id': 'AniKoto',
          'name': 'AniKoto',
          'lang': 'en',
          'type': 'anime',
          'version': '1.2.0',
          'description': 'Anime streaming — sub & dub',
          'domain': 'https://www.anikototv.to/home',
          'icon': 'icons/anikoto.png',
          'url': 'providers/anikoto.js',
          'sha256': '3d3ee18c770bbb261ab157c848e15dc10a33e47667b8d3c6b4c3ad2f81afecad',
          'nsfw': false,
        },
        // Duplicate id (case-insensitive) is dropped.
        <String, Object?>{
          'id': 'anikoto',
          'name': 'AniKoto duplicate',
          'url': 'providers/anikoto.js',
        },
        // Missing id/name falls back to the file stem.
        <String, Object?>{
          'name': 'HiAnime',
          'file': 'providers/HiAnime.js',
          'version': 'v2.0.0',
          'language': 'en',
          'tvTypes': <String>['Anime'],
          'hash': 'sha256-abc123',
          'iconUrl': 'https://cdn.example.com/hi.png',
          'nsfw': true,
        },
        // Absolute file URL is kept as-is.
        <String, Object?>{
          'id': 'fourkhdhub',
          'name': '4K HDHub',
          'url': 'https://cdn.example.com/fourkhdhub.js',
          'sha256': 'deadbeef',
          'site': 'https://4khdhub.fans',
        },
        // Row without any URL is skipped.
        <String, Object?>{'id': 'broken', 'name': 'Broken'},
      ],
    };

void main() {
  group('MOVEXA manifest parsing', () {
    final Uri manifestUri = Uri.parse(
      'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/index.json',
    );

    test('buildRemoteRepoFromMovexa reads ids, URLs, hashes and metadata', () {
      final RemoteRepoDraft draft =
          buildRemoteRepoFromMovexa(manifestUri, _sampleManifest());

      expect(draft.name, 'MOVEXA Providers');
      expect(draft.author, 'WItE-LynX');
      expect(draft.sources, hasLength(3));

      final RemoteSourceDraft ani = draft.sources[0];
      expect(ani.name, 'AniKoto');
      expect(ani.internalName, 'anikoto');
      expect(ani.language, 'en');
      expect(ani.version, 'v1.2.0');
      expect(ani.description, 'Anime streaming — sub & dub');
      expect(ani.domain, 'anikototv.to');
      expect(
        ani.pluginUrl,
        'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
        'providers/anikoto.js',
      );
      expect(
        ani.iconUrl,
        'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
        'icons/anikoto.png',
      );
      expect(
        ani.fileHash,
        'sha256-3d3ee18c770bbb261ab157c848e15dc10a33e47667b8d3c6b4c3ad2f81afecad',
      );
      expect(ani.nsfw, isFalse);

      final RemoteSourceDraft hi = draft.sources[1];
      expect(hi.internalName, 'hianime');
      expect(hi.version, 'v2.0.0');
      expect(
        hi.pluginUrl,
        'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
        'providers/HiAnime.js',
      );
      expect(hi.fileHash, 'sha256-abc123');
      expect(hi.iconUrl, 'https://cdn.example.com/hi.png');
      expect(hi.description, 'Anime');
      expect(hi.nsfw, isTrue);

      final RemoteSourceDraft hd = draft.sources[2];
      expect(hd.internalName, 'fourkhdhub');
      expect(hd.pluginUrl, 'https://cdn.example.com/fourkhdhub.js');
      expect(hd.fileHash, 'sha256-deadbeef');
      expect(hd.domain, '4khdhub.fans');
      expect(hd.version, 'v1.0.0');
      expect(hd.language, 'all');
    });

    test('manifest without a name uses the MOVEXA providers label', () {
      final Map<String, dynamic> manifest = <String, dynamic>{
        'schema': 'movexa-providers',
        'providers': <Object?>[
          <String, Object?>{'url': 'providers/anikoto.js'},
        ],
      };
      final RemoteRepoDraft draft =
          buildRemoteRepoFromMovexa(manifestUri, manifest);
      expect(draft.name, 'MOVEXA providers');
      expect(draft.author, 'MOVEXA providers');
      expect(draft.sources.single.internalName, 'anikoto');
      expect(draft.sources.single.name, 'anikoto');

      final RemoteRepoDraft githubForm = buildRemoteRepoFromMovexa(
        Uri.parse('https://github.com/WItE-LynX/movexa-providers'),
        manifest,
      );
      expect(githubForm.name, 'MOVEXA providers');
    });

    test('an empty manifest is rejected with a clear error', () {
      expect(
        () => buildRemoteRepoFromMovexa(
          manifestUri,
          <String, dynamic>{'schema': 'movexa-providers', 'sources': <Object?>[]},
        ),
        throwsA(isA<RemoteRepoException>()),
      );
      expect(
        () => buildRemoteRepoFromMovexa(
          manifestUri,
          <String, dynamic>{
            'sources': <Object?>[
              <String, Object?>{'name': 'No URL'},
            ],
          },
        ),
        throwsA(isA<RemoteRepoException>()),
      );
    });

    test('fetchRemoteRepo detects the MOVEXA shape over HTTP', () async {
      final HttpServer server =
          await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((HttpRequest request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(_sampleManifest()));
        await request.response.close();
      });

      final RemoteRepoDraft draft = await fetchRemoteRepo(
        'http://127.0.0.1:${server.port}/index.json',
      );
      expect(draft.name, 'MOVEXA Providers');
      expect(draft.sources, hasLength(3));
      expect(
        draft.sources.first.pluginUrl,
        'http://127.0.0.1:${server.port}/providers/anikoto.js',
      );
    });
  });

  group('_movexa ecosystem metadata', () {
    test('official repo URL and ecosystem flags are wired', () {
      expect(
        kMovexaOfficialRepoUrl,
        'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
        'index.json',
      );
      final SourceEcosystem movexa = kSourceEcosystems.firstWhere(
        (SourceEcosystem e) => e.id == 'movexa',
      );
      expect(movexa.name, 'MOVEXA');
      expect(movexa.description, 'JavaScript providers for MOVEXA');
      expect(movexa.showOpen, isTrue);
      expect(movexa.builtIn, isFalse);
      expect(movexa.repos, isEmpty);
      expect(movexa.officialRepoUrl, kMovexaOfficialRepoUrl);
      expect(movexa.repoHint, 'index.json URL');
      expect(movexa.sourceNoun, 'provider');
      expect(movexa.repoDialogTitle, 'Add MOVEXA repo');
      expect(movexa.repoDialogMessage, contains('sandboxed runtime'));
    });
  });

  group('SourceHost routing', () {
    test('provider tokens route to the right host', () {
      expect(SourceHost.hostFor('movexa:anikoto'), 'movexa');
      expect(SourceHost.hostFor('mihon:123'), 'mihon');
      expect(SourceHost.hostFor('aniyomi:456'), 'aniyomi');
      expect(SourceHost.hostFor('cloudstream:catalog'), 'cloudstream');
      expect(SourceHost.isMovexaProvider('movexa:anikoto'), isTrue);
      expect(SourceHost.isMovexaProvider('mihon:anikoto'), isFalse);
      expect(SourceHost.isMovexaProvider('anikoto'), isFalse);
    });

    test('paths route by directory and extension', () {
      const String androidPath =
          '/data/user/0/com.lynxd.movexa/files/movexa/providers/anikoto.js';
      const String windowsPath =
          r'C:\Users\test\AppData\Roaming\movexa\providers\fourkhdhub.js';
      expect(SourceHost.hostFor(androidPath), 'movexa');
      expect(SourceHost.hostFor(windowsPath), 'movexa');
      expect(SourceHost.isMovexaPath(androidPath), isTrue);
      expect(SourceHost.isMovexaPath(windowsPath), isTrue);
      // Same .js outside movexa/providers is not a MOVEXA provider.
      expect(SourceHost.isMovexaPath('/data/files/cloudstream/foo.js'), isFalse);
      expect(SourceHost.isMovexaPath('/movexa/providers/readme.txt'), isFalse);

      expect(
        SourceHost.hostFor('/data/files/cloudstream/foo.cs3'),
        'cloudstream',
      );
      expect(SourceHost.hostFor('/data/files/aniyomi/foo.apk'), 'aniyomi');
      expect(SourceHost.hostFor('/data/files/mihon/foo.apk'), 'mihon');
      expect(SourceHost.isMovexaPath('/data/files/mihon/foo.apk'), isFalse);
    });

    test('Mihon and Aniyomi tokens never reach the CloudStream channel',
        () async {
      // Reading-only Mihon has no video links and neither APK host exposes a
      // CloudStream home feed. On the host OS those channel calls would throw
      // MissingPluginException, so returning the inert result proves the
      // tokens are not forwarded to ExtensionHost.
      expect(
        await SourceHost.homePage(provider: 'mihon:123', data: ''),
        isNull,
      );
      expect(
        await SourceHost.homePage(provider: 'aniyomi:456', data: ''),
        isNull,
      );

      final ExtensionLinks mihonLinks = await SourceHost.links(
        provider: 'mihon:123',
        data: 'chapter-1',
      );
      expect(mihonLinks.links, isEmpty);
      expect(mihonLinks.subtitles, isEmpty);
      expect(mihonLinks.completed, isTrue);
      expect(mihonLinks.done, isTrue);

      final ExtensionLinks polled = await SourceHost.pollLinks(
        provider: 'mihon:123',
        data: 'chapter-1',
      );
      expect(polled.done, isTrue);
      expect(polled.links, isEmpty);
      await SourceHost.cancelLinks(provider: 'mihon:123', data: 'chapter-1');

      expect(await SourceHost.resetData(provider: 'mihon:123'), isFalse);
      expect(await SourceHost.resetData(provider: 'aniyomi:456'), isFalse);
    });

    test('install and load route by ecosystem without crossing hosts', () async {
      if (Platform.isAndroid) return;
      Matcher hostOnly(String hostLabel) => throwsA(
            isA<UnsupportedError>().having(
              (UnsupportedError error) => error.message,
              'message',
              contains(hostLabel),
            ),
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
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/ext.apk',
          ecosystemId: 'mihon',
        ),
        hostOnly('Mihon sources'),
      );
      await expectLater(
        SourceHost.install(
          url: 'https://example.com/ext.apk',
          ecosystemId: 'aniyomi',
        ),
        hostOnly('Aniyomi sources'),
      );
      await expectLater(
        SourceHost.install(url: 'https://example.com/plugin.cs3'),
        hostOnly('Source extensions'),
      );

      await expectLater(
        SourceHost.load('/data/files/movexa/providers/anikoto.js'),
        hostOnly('MOVEXA providers'),
      );
      await expectLater(
        SourceHost.load('/data/files/mihon/ext.apk'),
        hostOnly('Mihon sources'),
      );
      await expectLater(
        SourceHost.load('/data/files/aniyomi/ext.apk'),
        hostOnly('Aniyomi sources'),
      );
      await expectLater(
        SourceHost.load('/data/files/cloudstream/plugin.cs3'),
        hostOnly('Source extensions'),
      );
    });
  });

  group('MOVEXA source add flow', () {
    test('addRemoteRepo persists manifest sources and install bookkeeping',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SourceLibrary library =
          SourceLibrary(AppSettingsController(prefs));
      final RemoteRepoDraft draft = buildRemoteRepoFromMovexa(
        Uri.parse('https://example.com/index.json'),
        _sampleManifest(),
      );

      final SourceRepo repo = library.addRemoteRepo(
        'movexa',
        url: 'https://example.com/index.json',
        kind: SourceKind.streaming,
        draft: draft,
      );
      expect(repo.isCustom, isTrue);
      expect(repo.sources, hasLength(3));
      expect(
        repo.sources.map((SourceEntry source) => source.name).toList(),
        <String>['AniKoto', 'HiAnime', '4K HDHub'],
      );
      expect(
        repo.sources.every((SourceEntry source) => source.pluginUrl != null),
        isTrue,
      );

      // A fresh library rehydrates the same repo from SharedPreferences.
      final SourceLibrary reloaded =
          SourceLibrary(AppSettingsController(prefs));
      final SourceRepo restored = reloaded.customRepos('movexa').single;
      expect(restored.url, 'https://example.com/index.json');
      expect(restored.sources, hasLength(3));
      final SourceEntry ani = restored.sources.first;
      expect(ani.name, 'AniKoto');
      expect(ani.internalName, 'anikoto');
      expect(
        ani.pluginUrl,
        'https://example.com/providers/anikoto.js',
      );
      expect(ani.fileHash, startsWith('sha256-'));
      expect(ani.domain, 'anikototv.to');
      expect(reloaded.ecosystemForSource(ani)?.id, 'movexa');

      // Installing records the native provider token/path and enables it.
      expect(reloaded.sourceInstalled(ani), isFalse);
      reloaded
        ..recordExtensionInstall(
          ani,
          provider: 'movexa:anikoto',
          path: '/data/user/0/com.lynxd.movexa/files/movexa/providers/'
              'anikoto.js',
        )
        ..setSourceInstalled(ani, true);
      expect(reloaded.sourceInstalled(ani), isTrue);
      expect(reloaded.sourceEnabled(ani), isTrue);
      expect(reloaded.repoInstalled(restored), isTrue);
      expect(reloaded.extensionProvider(ani), 'movexa:anikoto');
      expect(
        reloaded.extensionPath(ani),
        endsWith('/movexa/providers/anikoto.js'),
      );
      expect(reloaded.installedSources, hasLength(1));
      expect(reloaded.installEpoch, greaterThan(0));
    });
  });

  group('JS bootstrap + wrapper', () {
    test('bootstrap exposes the channels/helpers the providers use', () {
      for (final String needle in <String>[
        'globalThis.__resolveFetch',
        'globalThis.__rejectFetch',
        'globalThis.__resolveCrypto',
        'globalThis.__fetch = function',
        'globalThis.__console = function',
        'globalThis.__callProvider = function',
        'globalThis.__callProviderT = function',
        'globalThis.sha256Hex = function',
        'globalThis.aesCtrDecrypt = function',
        'globalThis.base64ToBytes = function',
        'globalThis.htmlText = function',
        'globalThis.absUrl = function',
        'globalThis.unpackJs = function',
        'globalThis.extractVideo = function',
      ]) {
        expect(kMovexaJsBootstrap, contains(needle), reason: needle);
      }
      expect(kMovexaClearTimeoutShim, contains('clearTimeout'));
      expect(kMovexaJsBootstrap, contains('clearTimeout(timer)'));
    });

    test('wrapper registers the provider under its id and escapes ids', () {
      final String wrapped = wrapMovexaProviderSource(
        'my-provider',
        'function getInfo() { return { name: "Demo" }; }',
      );
      expect(wrapped, contains("var __SOURCE_ID = 'my-provider';"));
      expect(wrapped, contains('function getInfo()'));
      expect(wrapped, contains("globalThis.__providers['my-provider']"));
      expect(wrapped, contains('getVideoSources: typeof getVideoSources'));
      expect(wrapped, contains('getHomePage:     typeof getHomePage'));

      final String escaped = wrapMovexaProviderSource(
        "bad'id\nline",
        'var x = 1;',
      );
      expect(escaped, contains(r"var __SOURCE_ID = 'bad\'id\nline';"));
      expect(escaped, isNot(contains("__SOURCE_ID = 'bad'id")));
    });
  });

  group('crypto helpers', () {
    test('sha256 matches known NIST vectors', () {
      expect(
        movexaSha256Hex(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        movexaSha256Hex('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        movexaSha256Bytes(<int>[0x61, 0x62, 0x63]),
        movexaSha256Hex('abc'),
      );
      expect(
        movexaSha256Hex('MOVEXA'),
        '3657512620fc223cd2e11b85309cf3e71ec20bbacdba2565f2936f68cffe27d4',
      );
    });

    test('aes-256-ctr decrypts OpenSSL/Node-compatible ciphertext', () {
      // PyCryptodome AES.new(key, AES.MODE_CTR, nonce=b'', initial_value=iv)
      // over b'MOVEXA provider runtime test!!' with the NIST AES-256-CTR key.
      final String plain = movexaAesCtrDecryptToString(
        keyHex:
            '603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4',
        counterHex: 'f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff',
        data: Uint8List.fromList(
          <int>[
            0x46, 0x90, 0x2b, 0xb4, 0x01, 0x56, 0x36, 0x43, 0x2c, 0xf5, 0xfd,
            0x7c, 0xac, 0x05, 0xb7, 0x22, 0x28, 0x1b, 0x07, 0xe9, 0x3a, 0x0c,
            0x7c, 0x26, 0x20, 0x56, 0xf5, 0x48, 0xae, 0x44,
          ],
        ),
      );
      expect(plain, 'MOVEXA provider runtime test!!');
    });
  });

  group('movexaParseHomePage', () {
    test('maps rows and items, tolerating {sections: ...} and junk rows', () {
      final ExtensionHomePage page = movexaParseHomePage(
        <String, dynamic>{
          'sections': <Object?>[
            <String, Object?>{
              'title': 'Trending',
              'items': <Object?>[
                <String, Object?>{
                  'title': 'Frieren',
                  'url': 'https://anikototv.to/watch/frieren-abc12',
                  'cover': 'https://cdn.example.com/frieren.jpg',
                  'type': 'anime',
                  'score': 9.3,
                },
                <String, Object?>{'title': 'Missing URL'},
                'not a map',
              ],
            },
            <String, Object?>{'title': 'Empty', 'items': <Object?>[]},
            <String, Object?>{'items': <Object?>[]},
          ],
        },
        'movexa:anikoto',
        hasNext: true,
      );
      expect(page.hasNext, isTrue);
      expect(page.lists, hasLength(1));
      final ExtensionHomeList list = page.lists.single;
      expect(list.name, 'Trending');
      final ExtensionSearchResult item = list.items.single;
      expect(item.name, 'Frieren');
      expect(item.url, 'https://anikototv.to/watch/frieren-abc12');
      expect(item.apiName, 'movexa:anikoto');
      expect(item.posterUrl, 'https://cdn.example.com/frieren.jpg');
      expect(item.type, 'anime');
      expect(item.score, '9.3');
    });

    test('accepts a bare list and alternate field names', () {
      final ExtensionHomePage page = movexaParseHomePage(
        <Object?>[
          <String, Object?>{
            'name': 'Latest',
            'entries': <Object?>[
              <String, Object?>{
                'name': 'Avatar',
                'link': '/avatar',
                'poster': 'https://cdn.example.com/a.jpg',
                'quality': 1080,
              },
            ],
          },
        ],
        'provider',
      );
      expect(page.hasNext, isFalse);
      final ExtensionSearchResult item = page.lists.single.items.single;
      expect(item.name, 'Avatar');
      expect(item.url, '/avatar');
      expect(item.posterUrl, 'https://cdn.example.com/a.jpg');
      expect(item.quality, '1080p');
      expect(page.lists.single.name, 'Latest');
    });

    test('returns no lists for malformed input', () {
      expect(movexaParseHomePage(null, 'p').lists, isEmpty);
      expect(movexaParseHomePage('text', 'p').lists, isEmpty);
      expect(
        movexaParseHomePage(<String, Object?>{'sections': 'nope'}, 'p').lists,
        isEmpty,
      );
    });
  });

  group('movexaParseSearchResults', () {
    test('accepts list and {items: [...]} shapes', () {
      final List<ExtensionSearchResult> fromList = movexaParseSearchResults(
        <Object?>[
          <String, Object?>{
            'title': 'Naruto',
            'url': 'https://anikototv.to/watch/naruto-eybxz',
            'image': 'https://cdn.example.com/n.jpg',
            'rating': '8.4',
          },
          <String, Object?>{'title': 'No URL'},
        ],
        'movexa:anikoto',
      );
      expect(fromList, hasLength(1));
      expect(fromList.single.name, 'Naruto');
      expect(fromList.single.posterUrl, 'https://cdn.example.com/n.jpg');
      expect(fromList.single.score, '8.4');
      expect(fromList.single.apiName, 'movexa:anikoto');

      final List<ExtensionSearchResult> fromMap = movexaParseSearchResults(
        <String, Object?>{
          'items': <Object?>[
            <String, Object?>{
              'name': 'Avatar',
              'href': 'https://4khdhub.fans/avatar-movie-774/',
              'thumbnail': 'https://cdn.example.com/avatar.jpg',
            },
          ],
        },
        'movexa:fourkhdhub',
      );
      expect(fromMap.single.name, 'Avatar');
      expect(fromMap.single.url, 'https://4khdhub.fans/avatar-movie-774/');
      expect(fromMap.single.apiName, 'movexa:fourkhdhub');
      expect(movexaParseSearchResults(null, 'p'), isEmpty);
      expect(movexaParseSearchResults(<String, Object?>{'data': 'x'}, 'p'), isEmpty);
    });
  });

  group('movexaParseMedia', () {
    test('maps detail JSON including episode data and season/episode numbers', () {
      final ExtensionMedia media = movexaParseMedia(
        <String, Object?>{
          'title': 'Naruto',
          'url': 'https://anikototv.to/watch/naruto-eybxz',
          'cover': 'https://cdn.example.com/n.jpg',
          'description': 'A ninja story.',
          'year': '2002-10-03',
          'type': 'anime',
          'episodes': <Object?>[
            <String, Object?>{
              'title': 'Episode 1',
              'number': '1',
              'url': 'movexa://ep/1',
              'dub': 'sub,dub',
            },
            <String, Object?>{
              'name': 'Episode 2',
              'link': 'movexa://ep/2',
              'episode': 2,
              'season': '1',
            },
            <String, Object?>{'title': 'No data'},
          ],
        },
        provider: 'movexa:anikoto',
        url: 'https://anikototv.to/watch/naruto-eybxz',
      );
      expect(media.name, 'Naruto');
      expect(media.apiName, 'movexa:anikoto');
      expect(media.posterUrl, 'https://cdn.example.com/n.jpg');
      expect(media.plot, 'A ninja story.');
      expect(media.year, 2002);
      expect(media.type, 'anime');
      expect(media.episodes, hasLength(2));
      expect(media.episodes[0].name, 'Episode 1');
      expect(media.episodes[0].data, 'movexa://ep/1');
      expect(media.episodes[0].episode, 1);
      expect(media.episodes[0].dub, 'sub,dub');
      expect(media.episodes[1].data, 'movexa://ep/2');
      expect(media.episodes[1].season, 1);
      expect(media.episodes[1].episode, 2);
    });

    test('falls back to getEpisodes result and the supplied title', () {
      final ExtensionMedia media = movexaParseMedia(
        <String, Object?>{'description': 'Only a plot'},
        provider: 'movexa:hianime',
        url: 'https://hianime.to/watch/abc',
        name: 'Fallback Name',
        episodesFallback: <String, Object?>{
          'episodes': <Object?>[
            <String, Object?>{'url': 'hi://watch?anime=abc&ep=1'},
          ],
        },
      );
      expect(media.name, 'Fallback Name');
      expect(media.url, 'https://hianime.to/watch/abc');
      expect(media.plot, 'Only a plot');
      expect(media.episodes.single.name, 'Episode 1');
      expect(media.episodes.single.data, 'hi://watch?anime=abc&ep=1');
    });
  });

  group('movexaParseLinks', () {
    test('maps sources, subtitles, headers and inferred flags', () {
      final ExtensionLinks links = movexaParseLinks(<String, Object?>{
        'sources': <Object?>[
          <String, Object?>{
            'url': 'https://cdn.example.com/master.m3u8',
            'quality': '1080p',
            'name': 'HubCloud',
            'headers': <String, Object?>{'Referer': 'https://example.com/'},
          },
          <String, Object?>{
            'file': 'https://cdn.example.com/video.mp4',
            'label': '720p',
            'type': 'mp4',
          },
          <String, Object?>{'url': 'magnet:?xt=urn:btih:abc'},
          <String, Object?>{'url': 'not a url'},
          // Duplicate URLs are kept by the parser; callers dedupe if needed.
          <String, Object?>{'link': 'https://cdn.example.com/video.mp4'},
        ],
        'subtitles': <Object?>[
          <String, Object?>{
            'url': 'https://cdn.example.com/en.vtt',
            'lang': 'English',
          },
          <String, Object?>{
            'file': 'https://cdn.example.com/fr.vtt',
            'label': 'French',
          },
          <String, Object?>{'url': ''},
        ],
      });
      expect(links.done, isTrue);
      expect(links.completed, isTrue);
      expect(links.links, hasLength(3));

      final ExtensionLink hls = links.links[0];
      expect(hls.url, 'https://cdn.example.com/master.m3u8');
      expect(hls.name, 'HubCloud');
      expect(hls.isM3u8, isTrue);
      expect(hls.quality, '1080p');
      expect(hls.referer, 'https://example.com/');
      expect(hls.headers['Referer'], 'https://example.com/');
      expect(hls.source, isNull);

      final ExtensionLink mp4 = links.links[1];
      expect(mp4.url, 'https://cdn.example.com/video.mp4');
      expect(mp4.isM3u8, isFalse);
      expect(mp4.quality, '720p');
      expect(mp4.type, 'mp4');

      expect(links.subtitles, hasLength(2));
      expect(links.subtitles[0].lang, 'English');
      expect(links.subtitles[1].url, 'https://cdn.example.com/fr.vtt');
      expect(links.subtitles[1].lang, 'French');
    });

    test('accepts a bare source list and maps referer/DASH/DRM fields', () {
      final ExtensionLinks links = movexaParseLinks(<Object?>[
        <String, Object?>{
          'src': 'https://cdn.example.com/manifest.mpd',
          'server': 'Vega',
          'label': '1080p',
          'isDash': true,
          'drmKid': 'kid1',
          'drmKey': 'key1',
        },
        <String, Object?>{
          'url': 'https://cdn.example.com/stream',
          'referer': 'https://ref.example/',
          'hls': true,
        },
      ]);
      expect(links.links, hasLength(2));
      expect(links.subtitles, isEmpty);
      final ExtensionLink dash = links.links[0];
      expect(dash.isDash, isTrue);
      expect(dash.isM3u8, isFalse);
      expect(dash.source, 'Vega');
      expect(dash.quality, '1080p');
      expect(dash.drmKid, 'kid1');
      expect(dash.drmKey, 'key1');
      final ExtensionLink other = links.links[1];
      expect(other.isM3u8, isTrue);
      expect(other.referer, 'https://ref.example/');
    });

    test('malformed payloads produce empty links', () {
      expect(movexaParseLinks(null).links, isEmpty);
      expect(movexaParseLinks('nope').links, isEmpty);
      expect(movexaParseLinks(<String, Object?>{'sources': 'x'}).links, isEmpty);
    });
  });

  group('MOVEXA onboarding', () {
    RemoteRepoDraft officialDraft() => buildRemoteRepoFromMovexa(
          Uri.parse(kMovexaOfficialRepoUrl),
          _sampleManifest(),
        );

    tearDown(() {
      SourceLibrary.debugOfficialRepoLoader = null;
    });

    test('adds the official repo once and persists the onboarded flag',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SourceLibrary library = SourceLibrary(AppSettingsController(prefs));
      int calls = 0;
      SourceLibrary.debugOfficialRepoLoader = (String url) async {
        calls++;
        expect(url, kMovexaOfficialRepoUrl);
        return officialDraft();
      };

      expect(await library.ensureOfficialMovexaRepo(), isTrue);
      expect(calls, 1);
      expect(prefs.getBool('settings_prefs.sources.movexa.onboarded'), isTrue);
      final List<SourceRepo> repos = library.customRepos('movexa');
      expect(repos, hasLength(1));
      expect(repos.single.url, kMovexaOfficialRepoUrl);
      expect(repos.single.name, 'MOVEXA Providers');
      expect(repos.single.isCustom, isTrue);
      expect(repos.single.sources, hasLength(3));
      expect(repos.single.sources.first.name, 'AniKoto');
      expect(
        repos.single.sources.first.pluginUrl,
        'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
        'providers/anikoto.js',
      );
      expect(repos.single.sources.first.fileHash, startsWith('sha256-'));
      expect(repos.single.sources.first.preview, isFalse);

      // Second run is a no-op; the loader is not called again.
      expect(await library.ensureOfficialMovexaRepo(), isFalse);
      expect(calls, 1);
      expect(library.customRepos('movexa'), hasLength(1));
    });

    test('offline failure is silent and retried on the next attempt', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SourceLibrary library = SourceLibrary(AppSettingsController(prefs));
      SourceLibrary.debugOfficialRepoLoader = (String url) async {
        throw const RemoteRepoException('offline');
      };

      expect(await library.ensureOfficialMovexaRepo(), isFalse);
      expect(prefs.getBool('settings_prefs.sources.movexa.onboarded'), isNull);
      expect(library.customRepos('movexa'), isEmpty);

      SourceLibrary.debugOfficialRepoLoader =
          (String url) async => officialDraft();
      expect(await library.ensureOfficialMovexaRepo(), isTrue);
      expect(prefs.getBool('settings_prefs.sources.movexa.onboarded'), isTrue);
      expect(library.customRepos('movexa'), hasLength(1));
    });

    test('an already-added official repo just marks onboarding complete',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SourceLibrary library = SourceLibrary(AppSettingsController(prefs));
      library.addRemoteRepo(
        'movexa',
        url: kMovexaOfficialRepoUrl,
        kind: SourceKind.streaming,
        draft: officialDraft(),
      );
      int calls = 0;
      SourceLibrary.debugOfficialRepoLoader = (String url) async {
        calls++;
        return officialDraft();
      };

      expect(await library.ensureOfficialMovexaRepo(), isFalse);
      expect(calls, 0);
      expect(prefs.getBool('settings_prefs.sources.movexa.onboarded'), isTrue);
      expect(library.customRepos('movexa'), hasLength(1));
    });

    test('respects the onboarded flag even if the repo was removed', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'settings_prefs.sources.movexa.onboarded': true,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final SourceLibrary library = SourceLibrary(AppSettingsController(prefs));
      int calls = 0;
      SourceLibrary.debugOfficialRepoLoader = (String url) async {
        calls++;
        return officialDraft();
      };
      // The preference could be stored either bare or through the settings
      // namespace depending on the controller; set it via the controller to
      // make the test independent of the storage key layout.
      library.settings.setPrefBool('sources.movexa.onboarded', true);

      expect(await library.ensureOfficialMovexaRepo(), isFalse);
      expect(calls, 0);
      expect(library.customRepos('movexa'), isEmpty);
    });
  });
}
