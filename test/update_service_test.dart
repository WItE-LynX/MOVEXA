import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/build_info.dart';
import 'package:movexa/core/update/update_service.dart';

List<Map<String, Object?>> _releaseAssets() => <Map<String, Object?>>[
      <String, Object?>{
        'name': 'MOVEXA-v1.2.0-arm64-v8a.apk',
        'browser_download_url':
            'https://github.com/WItE-LynX/MOVEXA/releases/download/'
                'v1.2.0/MOVEXA-v1.2.0-arm64-v8a.apk',
        'size': 12345,
        'digest': 'sha256:AABBCCDD',
      },
      <String, Object?>{
        'name': 'MOVEXA-v1.2.0-armeabi-v7a.apk',
        'browser_download_url':
            'https://github.com/WItE-LynX/MOVEXA/releases/download/'
                'v1.2.0/MOVEXA-v1.2.0-armeabi-v7a.apk',
        'size': 11000,
      },
      <String, Object?>{
        'name': 'MOVEXA-v1.2.0-universal.apk',
        'browser_download_url':
            'https://github.com/WItE-LynX/MOVEXA/releases/download/'
                'v1.2.0/MOVEXA-v1.2.0-universal.apk',
        'size': 20000,
      },
      <String, Object?>{
        'name': 'MOVEXA-v1.2.0-arm64-v8a.apk.sha256',
        'browser_download_url': 'https://example.com/MOVEXA.sha256',
        'size': 64,
      },
      <String, Object?>{
        'name': 'release-notes.txt',
        'browser_download_url': 'https://example.com/notes.txt',
        'size': 128,
      },
    ];

void main() {
  group('UpdateService constants', () {
    test('uses GitHub first and Codeberg as fallback', () {
      expect(UpdateService.appRepo, 'WItE-LynX/MOVEXA');
      expect(UpdateService.channelName, 'com.lynxd.movexa/updater');
      expect(UpdateService.latestUrls, <String>[
        'https://api.github.com/repos/WItE-LynX/MOVEXA/releases/latest',
        'https://codeberg.org/api/v1/repos/WItE-LynX/MOVEXA/releases/latest',
      ]);
      expect(
        UpdateService.currentVersion,
        UpdateService.currentVersionFromBuild(BuildInfo.version),
      );
    });
  });

  group('currentVersionFromBuild / normalizeTag', () {
    test('extracts the numeric version from BuildInfo strings', () {
      expect(UpdateService.currentVersionFromBuild('0.1.0 (1)'), '0.1.0');
      expect(UpdateService.currentVersionFromBuild('v2.3.4+7'), '2.3.4');
      expect(UpdateService.currentVersionFromBuild('  1.2  '), '1.2');
      expect(UpdateService.currentVersionFromBuild('V1.0.0-beta2'), '1.0.0');
      expect(UpdateService.currentVersionFromBuild('custom'), 'custom');
    });

    test('strips a leading v from release tags', () {
      expect(UpdateService.normalizeTag(' v1.2.3 '), '1.2.3');
      expect(UpdateService.normalizeTag('V2.0.0'), '2.0.0');
      expect(UpdateService.normalizeTag('1.0.0'), '1.0.0');
      expect(UpdateService.normalizeTag('  '), '');
    });
  });

  group('compareVersions', () {
    test('orders numeric cores correctly', () {
      expect(UpdateService.compareVersions('1.2.3', '1.2.2'), greaterThan(0));
      expect(UpdateService.compareVersions('1.2.2', '1.2.3'), lessThan(0));
      expect(UpdateService.compareVersions('1.10.0', '1.9.9'), greaterThan(0));
      expect(UpdateService.compareVersions('2.0', '2.0.0'), 0);
      expect(UpdateService.compareVersions('v1.0.0', '1.0'), 0);
      expect(UpdateService.compareVersions('1.0.0+7', '1.0.0+9'), 0);
      expect(UpdateService.compareVersions('0.1.0', '0.1.1'), lessThan(0));
    });

    test('orders pre-releases below finals and by trailing number', () {
      expect(
        UpdateService.compareVersions('1.0.0', '1.0.0-beta2'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.0.0-beta2', '1.0.0'),
        lessThan(0),
      );
      expect(
        UpdateService.compareVersions('1.0.0-beta2', '1.0.0-beta1'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.0.0-beta10', '1.0.0-beta2'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.0.0-beta', '1.0.0-alpha'),
        0,
      );
      // Core version wins over a pre-release label.
      expect(
        UpdateService.compareVersions('2.0.0-beta1', '1.9.9'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.9.9', '2.0.0-beta1'),
        lessThan(0),
      );
    });
  });

  group('normalizeSha256', () {
    test('strips common prefixes and lowercases', () {
      expect(UpdateService.normalizeSha256('SHA256:AABBcc'), 'aabbcc');
      expect(UpdateService.normalizeSha256('sha256-aabbcc'), 'aabbcc');
      expect(UpdateService.normalizeSha256('  AABBCC  '), 'aabbcc');
      expect(UpdateService.normalizeSha256('sha256:'), '');
    });
  });

  group('pickApk', () {
    test('prefers the device ABI in device order, then universal', () {
      final List<dynamic> assets = _releaseAssets();
      expect(
        UpdateService.pickApk(assets, <String>['arm64-v8a'])!.name,
        'MOVEXA-v1.2.0-arm64-v8a.apk',
      );
      expect(
        UpdateService.pickApk(assets, <String>['armeabi-v7a', 'arm64-v8a'])!
            .name,
        'MOVEXA-v1.2.0-armeabi-v7a.apk',
      );
      expect(
        UpdateService.pickApk(assets, <String>['arm64-v8a', 'armeabi-v7a'])!
            .name,
        'MOVEXA-v1.2.0-arm64-v8a.apk',
      );
      expect(
        UpdateService.pickApk(assets, <String>['x86_64'])!.name,
        'MOVEXA-v1.2.0-universal.apk',
      );
      // Empty ABI list falls back to the documented default order.
      expect(
        UpdateService.pickApk(assets, <String>[])!.name,
        'MOVEXA-v1.2.0-arm64-v8a.apk',
      );
    });

    test('reads browser_download_url, download_url and digest', () {
      final UpdateAsset? picked = UpdateService.pickApk(
        <dynamic>[
          <String, Object?>{
            'name': 'MOVEXA-ARM64-V8A.APK',
            'download_url': 'https://codeberg.org/WItE-LynX/MOVEXA/'
                'releases/download/v1.2.0/arm64.apk',
            'size': 99,
            'sha256': 'sha256-DEADBEEF',
          },
        ],
        <String>['arm64-v8a'],
      );
      expect(picked, isNotNull);
      expect(picked!.name, 'MOVEXA-ARM64-V8A.APK');
      expect(
        picked.url,
        'https://codeberg.org/WItE-LynX/MOVEXA/releases/download/v1.2.0/'
        'arm64.apk',
      );
      expect(picked.size, 99);
      expect(picked.sha256, 'deadbeef');
    });

    test('falls back to the first APK when no ABI/universal matches', () {
      final UpdateAsset? picked = UpdateService.pickApk(
        <dynamic>[
          <String, Object?>{
            'name': 'MOVEXA-v1.2.0-arm64-v8a.apk',
            'browser_download_url': 'https://example.com/arm64.apk',
            'size': 10,
          },
          <String, Object?>{
            'name': 'MOVEXA-v1.2.0-armeabi-v7a.apk',
            'browser_download_url': 'https://example.com/v7a.apk',
            'size': 8,
          },
        ],
        <String>['x86_64'],
      );
      expect(picked!.name, 'MOVEXA-v1.2.0-arm64-v8a.apk');
    });

    test('ignores non-APKs, missing URLs and malformed rows', () {
      expect(UpdateService.pickApk(<dynamic>[], <String>['arm64-v8a']), isNull);
      expect(
        UpdateService.pickApk(
          <dynamic>[
            'not a map',
            <String, Object?>{'name': 'notes.txt', 'browser_download_url': 'u'},
            <String, Object?>{
              'name': 'empty.apk',
              'browser_download_url': '  ',
            },
            <String, Object?>{'browser_download_url': 'https://x/a.apk'},
          ],
          <String>['arm64-v8a'],
        ),
        isNull,
      );
    });
  });

  group('parseRelease', () {
    test('returns UpdateInfo when newer with a matching APK', () {
      final UpdateInfo? info = UpdateService.parseRelease(
        <String, Object?>{
          'tag_name': 'v1.2.0',
          'body': '  Bug fixes\nand polish  ',
          'prerelease': false,
          'draft': false,
          'assets': _releaseAssets(),
        },
        currentVersion: '0.1.0',
        abis: <String>['arm64-v8a'],
      );
      expect(info, isNotNull);
      expect(info!.version, '1.2.0');
      expect(info.notes, 'Bug fixes\nand polish');
      expect(info.assetName, 'MOVEXA-v1.2.0-arm64-v8a.apk');
      expect(info.apkUrl, contains('MOVEXA-v1.2.0-arm64-v8a.apk'));
      expect(info.apkSize, 12345);
      expect(info.apkSha256, 'aabbccdd');
      expect(info.isPrerelease, isFalse);
    });

    test('honours the device ABI and prerelease flag', () {
      final UpdateInfo? info = UpdateService.parseRelease(
        <String, Object?>{
          'tag_name': 'v1.3.0-beta2',
          'body': '',
          'prerelease': true,
          'assets': _releaseAssets(),
        },
        currentVersion: '1.2.0',
        abis: <String>['armeabi-v7a'],
      );
      expect(info, isNotNull);
      expect(info!.version, '1.3.0-beta2');
      expect(info.assetName, 'MOVEXA-v1.2.0-armeabi-v7a.apk');
      expect(info.isPrerelease, isTrue);
    });

    test('returns null for drafts, older/equal tags and missing APKs', () {
      Map<String, Object?> release({
        String? tag = 'v1.2.0',
        bool draft = false,
        List<dynamic>? assets,
      }) =>
          <String, Object?>{
            if (tag != null) 'tag_name': tag,
            'draft': draft,
            'assets': assets ?? _releaseAssets(),
          };

      expect(
        UpdateService.parseRelease(
          release(draft: true),
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: 'v1.2.0'),
          currentVersion: '1.2.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: 'v1.1.9'),
          currentVersion: '1.2.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: 'v1.2.0', assets: <dynamic>[]),
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: 'v1.2.0', assets: <dynamic>[
            <String, Object?>{
              'name': 'notes.txt',
              'browser_download_url': 'https://example.com/notes.txt',
            },
          ]),
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: '   '),
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          release(tag: null),
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
      expect(
        UpdateService.parseRelease(
          'not a map',
          currentVersion: '0.1.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
    });
  });

  group('sha256File', () {
    test('hashes a file in streamed chunks', () async {
      final Directory dir =
          await Directory.systemTemp.createTemp('movexa_update_sha_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final File file = File('${dir.path}${Platform.pathSeparator}abc.bin');
      await file.writeAsString('abc');
      expect(
        await UpdateService.sha256File(file),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );

      final File empty = File('${dir.path}${Platform.pathSeparator}empty.bin');
      await empty.writeAsBytes(const <int>[]);
      expect(
        await UpdateService.sha256File(empty),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });
  });
}
