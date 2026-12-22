import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/companions/companion_overlay.dart';
import 'package:movexa/features/companions/data/companion_catalogue.dart';
import 'package:movexa/features/companions/data/companion_import.dart';
import 'package:movexa/features/companions/data/companion_library.dart';
import 'package:movexa/features/companions/data/companion_models.dart';
import 'package:movexa/features/companions/data/companion_seed.dart';
import 'package:movexa/features/player/local_video_player_screen.dart';
import 'package:movexa/features/player/player_episode.dart';
import 'package:movexa/features/player/player_settings.dart';
import 'package:movexa/features/profiles/profile_backgrounds.dart';
import 'package:movexa/features/senpai/senpai_screen.dart';
import 'package:movexa/features/settings/companion_artwork_screen.dart';

import 'test_harness.dart';

/// A valid 1x1 PNG reused for imported frame fixtures.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
  '+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

/// The same PNG bytes with only the IHDR width/height patched, which is all
/// the importer reads when it lays out synthesized frames.
Uint8List _pngSized(int width, int height) {
  final Uint8List bytes = Uint8List.fromList(_png);
  ByteData.sublistView(bytes).setUint32(16, width);
  ByteData.sublistView(bytes).setUint32(20, height);
  return bytes;
}

Map<String, dynamic> _companionJson({
  String id = 'nova',
  String name = 'Nova',
  String art = 'nova_art',
  List<int> frames = const <int>[1, 2],
  String render = 'sprite',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'source': 'Test Studio',
    'tagline': 'A test companion',
    'accent': '#37c5cc',
    'preview_frame': frames.first,
    'order': 5,
    'render': render,
    'art': art,
    'canvas_h': 144,
    'scale': 1.0,
    'pose_labels': <String, String>{'guitar': 'Hum', 'box': 'Clone'},
    'frame_anim': <String, dynamic>{
      'art': '${art}_frames',
      'canvas': 144,
      'rects': <String, dynamic>{
        for (final int frame in frames) '$frame': <int>[10, 5, 80, 120],
      },
      'clips': <String, dynamic>{
        'idle': <String, dynamic>{
          'frames': frames,
          'fps': 8,
          'hold': false,
        },
        'walk_side': <String, dynamic>{
          'frames': <int>[frames.last],
          'fps': 10,
          'scale': 1.0,
          'y': 0.0,
        },
      },
      'eyes': <String, dynamic>{
        '1': <List<int>>[
          <int>[30, 40, 12, 8],
        ],
      },
    },
  };
}

Uint8List _zip(Map<String, List<int>> entries) {
  final Archive archive = Archive();
  for (final MapEntry<String, List<int>> entry in entries.entries) {
    archive.add(ArchiveFile.bytes(entry.key, entry.value));
  }
  return ZipEncoder().encodeBytes(archive);
}

Uint8List _nestedZip({
  String id = 'nova',
  String name = 'Nova',
  String folder = '',
  String art = 'nova_art',
  List<int> frames = const <int>[1, 2],
  Map<String, dynamic>? metadata,
  Set<int> omitFrames = const <int>{},
  List<int>? frameBytes,
  String? jsonFileName,
  String? jsonText,
  Map<String, List<int>> extra = const <String, List<int>>{},
}) {
  final String package = folder.isEmpty ? id : folder;
  final String prefix = package.isEmpty ? '' : '$package/';
  final Map<String, dynamic> json =
      metadata ?? _companionJson(id: id, name: name, art: art, frames: frames);
  final Map<String, List<int>> entries = <String, List<int>>{
    '$prefix${jsonFileName ?? '$id.json'}':
        utf8.encode(jsonText ?? jsonEncode(json)),
    if (package.isNotEmpty)
      '${prefix}README.txt': utf8.encode('Test companion package'),
  };
  for (final int frame in frames) {
    if (omitFrames.contains(frame)) continue;
    entries['$prefix${art}_frames/frame${frame.toString().padLeft(2, '0')}.png'] =
        frameBytes ?? _png;
  }
  entries.addAll(extra);
  return _zip(entries);
}

Uint8List _flatZip({
  String id = 'nova',
  String name = 'Nova',
  List<int> frames = const <int>[1, 2],
}) {
  return _zip(<String, List<int>>{
    '$id/$id.json': utf8.encode(jsonEncode(
      _companionJson(id: id, name: name, frames: frames),
    )),
    for (final int frame in frames)
      '$id/frame${frame.toString().padLeft(2, '0')}.png': _png,
  });
}

String _shimejiActionsXml({required bool japanese}) {
  if (japanese) {
    return '\uFEFF<?xml version="1.0" encoding="UTF-8" ?>\n'
        '<マスコット xmlns="http://www.group-finity.com/Mascot">\n'
        '  <動作リスト>\n'
        '    <動作 名前="立つ" 種類="静止"><アニメーション>'
        '<ポーズ 画像="/shime1.png" 基準座標="64,128" 長さ="250" />'
        '</アニメーション></動作>\n'
        '    <動作 名前="歩く" 種類="移動"><アニメーション>'
        '<ポーズ 画像="/shime1.png" 長さ="6" />'
        '<ポーズ 画像="/shime2.png" 長さ="6" />'
        '<ポーズ 画像="/shime1.png" 長さ="6" />'
        '<ポーズ 画像="/shime3.png" 長さ="6" />'
        '</アニメーション></動作>\n'
        '    <動作 名前="座る" 種類="静止"><アニメーション>'
        '<ポーズ 画像="/shime11.png" 長さ="250" />'
        '</アニメーション></動作>\n'
        '    <動作 名前="寝そべる" 種類="静止"><アニメーション>'
        '<ポーズ 画像="/shime21.png" 長さ="250" />'
        '</アニメーション></動作>\n'
        '  </動作リスト>\n'
        '</マスコット>\n';
  }
  return '<?xml version="1.0" encoding="UTF-8" ?>\n'
      '<Mascot xmlns="http://www.group-finity.com/Mascot">\n'
      '  <ActionList>\n'
      '    <Action Name="Stand" Type="Stay"><Animation>'
      '<Pose Image="/shime1.png" ImageAnchor="64,128" Duration="250" />'
      '</Animation></Action>\n'
      '    <Action Name="Walk" Type="Move"><Animation>'
      '<Pose Image="/shime1.png" Duration="6" />'
      '<Pose Image="/shime2.png" Duration="6" />'
      '<Pose Image="/shime1.png" Duration="6" />'
      '<Pose Image="/shime3.png" Duration="6" />'
      '</Animation></Action>\n'
      '    <Action Name="Sit" Type="Stay"><Animation>'
      '<Pose Image="/shime11.png" Duration="250" />'
      '</Animation></Action>\n'
      '    <Action Name="Sprawl" Type="Stay"><Animation>'
      '<Pose Image="/shime21.png" Duration="250" />'
      '</Animation></Action>\n'
      '    <Action Name="Creep" Type="Move"><Animation>'
      '<Pose Image="/shime20.png" Duration="28" />'
      '<Pose Image="/shime20.png" Duration="4" />'
      '<Pose Image="/shime21.png" Duration="4" />'
      '</Animation></Action>\n'
      '    <Action Name="Pinched" Type="Embedded"><Animation>'
      '<Pose Image="/shime9.png" Duration="5" />'
      '</Animation></Action>\n'
      '    <Action Name="Falling" Type="Embedded"><Animation>'
      '<Pose Image="/shime4.png" Duration="250" />'
      '</Animation></Action>\n'
      '    <Action Name="Jumping" Type="Embedded"><Animation>'
      '<Pose Image="/shime22.png" Duration="250" />'
      '</Animation></Action>\n'
      '  </ActionList>\n'
      '</Mascot>\n';
}

Matcher _importError(Pattern message) {
  return throwsA(
    isA<CompanionImportException>().having(
      (CompanionImportException error) => error.message,
      'message',
      contains(message),
    ),
  );
}

FileImage _importedFileProvider(ImageProvider<Object> provider) {
  if (provider is ResizeImage) {
    return _importedFileProvider(provider.imageProvider);
  }
  return provider as FileImage;
}

/// Media player stub so the player chrome can be tested without libmpv.
class _FakePlayer implements Player {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #state) return _FakePlayerState();
    if (invocation.isMethod) return Future<void>.value();
    return null;
  }
}

/// Reports playing so the controls auto-hide timer can be exercised.
class _FakePlayerState implements PlayerState {
  @override
  bool get playing => true;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #playing) return true;
    if (invocation.memberName == #completed ||
        invocation.memberName == #buffering) {
      return false;
    }
    if (invocation.memberName == #position ||
        invocation.memberName == #duration ||
        invocation.memberName == #buffer) {
      return Duration.zero;
    }
    if (invocation.memberName == #volume) return 100.0;
    if (invocation.memberName == #rate) return 1.0;
    if (invocation.memberName == #subtitle) return const <String>[];
    if (invocation.isGetter) return null;
    return Future<void>.value();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('movexa_companion_import_');
    CompanionCatalogue.instance.resetForTesting();
  });

  tearDown(() {
    CompanionCatalogue.instance.resetForTesting();
    try {
      if (root.existsSync()) root.deleteSync(recursive: true);
    } catch (_) {
      // Best-effort temp cleanup on Windows.
    }
  });

  group('built-in companions and backgrounds', () {
    test('exactly Sassy, Xeia and LynX are bundled and every frame loads',
        () async {
      expect(
        kCompanions.map((CompanionSeed seed) => seed.id).toList(),
        <String>['sassy', 'xeia', 'lynx'],
      );
      final CompanionSeed lynx =
          kCompanions.firstWhere((CompanionSeed seed) => seed.id == 'lynx');
      expect(lynx.name, 'LynX');
      expect(lynx.isDefault, isFalse);
      expect(lynx.isImported, isFalse);
      expect(lynx.frameCount, 30);
      expect(lynx.usedFrames.length, 30);
      expect(lynx.usedFrames.first, 1);
      // LynX frames are sparse in the original package (30 PNGs numbered up
      // to frame41).
      expect(lynx.usedFrames.last, 41);
      expect(lynx.previewFrame, 10);
      expect(lynx.clips.length, 21);
      expect(lynx.eyes, isNotEmpty);
      expect(lynx.frameRect(1), isNotNull);

      for (final CompanionSeed seed in kCompanions) {
        expect(seed.isImported, isFalse, reason: seed.id);
        expect(seed.clips.length, 21, reason: seed.id);
        expect(seed.frameImage(seed.previewFrame), isA<AssetImage>());
        for (final int frame in seed.usedFrames) {
          expect(seed.frameRect(frame), isNotNull,
              reason: '${seed.id} frame$frame');
          final ByteData bytes = await rootBundle.load(seed.frameAsset(frame));
          expect(bytes.lengthInBytes, greaterThan(0),
              reason: '${seed.id} frame$frame');
        }
      }
    });

    test('bundles exactly the 46 WebP Who is watching backgrounds', () {
      expect(profileBackgroundAssets.length, 46);
      expect(profileBackgroundAssets.toSet().length, 46);
      for (int index = 0; index < profileBackgroundAssets.length; index++) {
        final String expected =
            'assets/backgrounds/profile/profile_${(index + 1).toString().padLeft(2, '0')}.webp';
        expect(profileBackgroundAssets[index], expected);
      }
      final List<FileSystemEntity> files =
          Directory('assets/backgrounds/profile')
              .listSync()
              .whereType<File>()
              .toList();
      expect(files.length, 46);
      for (final String asset in profileBackgroundAssets) {
        final File file = File(asset);
        expect(file.existsSync(), isTrue, reason: asset);
        final Uint8List bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(0), reason: asset);
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
      }
      expect(
        File('assets/backgrounds/profile/profile_47.webp').existsSync(),
        isFalse,
      );
      expect(
        File('assets/backgrounds/profile/profile_60.webp').existsSync(),
        isFalse,
      );
    });
  });

  group('companion ZIP import', () {
    test('imports the user_assets package layout and reloads from disk',
        () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final Uint8List zip = _nestedZip(
        id: 'nova',
        name: 'Nova',
        folder: 'nova_test-studio',
        art: 'nova_art',
      );

      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.id, 'nova');
      expect(seed.name, 'Nova');
      expect(seed.isImported, isTrue);
      expect(seed.isDefault, isFalse);
      expect(seed.clips.length, 2);
      expect(seed.clip('idle').frames, <int>[1, 2]);
      expect(seed.clip('walk_side').fps, 10);
      expect(seed.poseLabel('guitar', 'Guitar'), 'Hum');
      expect(seed.eyesFor(1).length, 1);
      expect(seed.frameRect(1)?.width, 80);
      expect(seed.frameImage(1), isA<FileImage>());
      expect(seed.frameImage(1, decodePx: 96), isA<ResizeImage>());

      final String packageDir = '${root.path}${Platform.pathSeparator}nova';
      expect(seed.importedDirectory, packageDir);
      expect(File('$packageDir${Platform.pathSeparator}nova.json').existsSync(),
          isTrue);
      expect(
        File('$packageDir${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame01.png')
            .readAsBytesSync(),
        _png,
      );
      expect(
        File('$packageDir${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame02.png')
            .existsSync(),
        isTrue,
      );

      // Simulated app restart: the catalogue rescans app-private storage.
      CompanionCatalogue.instance.resetForTesting();
      await CompanionCatalogue.instance.initialize(root: root);
      expect(
        CompanionCatalogue.instance.imported
            .map((CompanionSeed item) => item.id)
            .toList(),
        <String>['nova'],
      );
      final CompanionSeed restored =
          CompanionCatalogue.instance.imported.single;
      expect(restored.name, 'Nova');
      expect(restored.isImported, isTrue);

      final AppSettingsController settings = await testSettings();
      settings.setPrefString(CompanionLibrary.activeKey, 'nova');
      final CompanionLibrary library = CompanionLibrary(settings: settings);
      expect(
        library.companions.map((CompanionSeed item) => item.id).toList(),
        <String>['sassy', 'xeia', 'lynx', 'nova'],
      );
      expect(library.activeCompanion.id, 'nova');
      expect(library.activeCompanion.isImported, isTrue);
      expect(library.unlockedCount, 4);
      library.select(restored);
      expect(CompanionLibrary(settings: settings).activeCompanion.id, 'nova');
    });

    test('accepts flat <id>/frameNN.png packages', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final Uint8List zip = _flatZip(
        id: 'flatpack',
        name: 'Flat Pack',
        frames: const <int>[1, 3],
      );
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.id, 'flatpack');
      expect(seed.name, 'Flat Pack');
      expect(seed.usedFrames, <int>[1, 3]);
      expect(seed.frameCount, 2);
      final String framesDir =
          '${root.path}${Platform.pathSeparator}flatpack${Platform.pathSeparator}frames';
      expect(
        File('$framesDir${Platform.pathSeparator}frame03.png').existsSync(),
        isTrue,
      );
    });

    test('re-importing the same id replaces the stored package', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      await CompanionCatalogue.instance.importZip(
        _nestedZip(id: 'nova', name: 'Nova One', frames: const <int>[1, 2]),
      );
      final CompanionSeed replacement =
          await CompanionCatalogue.instance.importZip(
        _nestedZip(
          id: 'nova',
          name: 'Nova Two',
          art: 'nova_v2',
          frames: const <int>[1],
        ),
      );
      expect(replacement.name, 'Nova Two');
      expect(
        CompanionCatalogue.instance.imported
            .where((CompanionSeed seed) => seed.id == 'nova')
            .length,
        1,
      );
      final String packageDir = '${root.path}${Platform.pathSeparator}nova';
      expect(
        File('$packageDir${Platform.pathSeparator}nova.json')
            .readAsStringSync(),
        contains('Nova Two'),
      );
      expect(
        File('$packageDir${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame01.png')
            .existsSync(),
        isTrue,
      );
      expect(
        File('$packageDir${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame02.png')
            .existsSync(),
        isFalse,
      );
      final List<String> entries = root
          .listSync()
          .map((FileSystemEntity entity) =>
              entity.path.split(Platform.pathSeparator).last)
          .toList();
      expect(entries, <String>['nova']);
    });

    test('rejects empty, non-ZIP, truncated and corrupt archives', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      expect(() => parseCompanionZip(Uint8List(0)), _importError('empty'));
      expect(
        () => parseCompanionZip(Uint8List.fromList(utf8.encode('not a zip'))),
        _importError('Not a valid companion ZIP'),
      );
      final Uint8List valid =
          _nestedZip(id: 'nova', name: 'Nova', frames: const <int>[1]);
      expect(
        () => parseCompanionZip(
          Uint8List.fromList(valid.sublist(0, valid.length ~/ 2)),
        ),
        _importError('Not a valid companion ZIP'),
      );
      final Uint8List corrupted = Uint8List.fromList(valid);
      corrupted[corrupted.length - 1] ^= 0xFF;
      expect(
        () => parseCompanionZip(corrupted),
        _importError('Not a valid companion ZIP'),
      );
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(root.listSync(), isEmpty);
    });

    test('rejects traversal, absolute and unsafe paths', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      for (final String unsafe in <String>[
        '../escape.txt',
        'nova/../../escape.txt',
        r'..\escape.txt',
        '/absolute.txt',
        'C:/evil.txt',
      ]) {
        final Uint8List zip = _nestedZip(
          id: 'nova',
          frames: const <int>[1],
          extra: <String, List<int>>{unsafe: utf8.encode('nope')},
        );
        await expectLater(
          CompanionCatalogue.instance.importZip(zip),
          _importError('Unsafe path'),
        );
      }
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(root.listSync(), isEmpty);
      expect(File('${root.parent.path}/escape.txt').existsSync(), isFalse);
    });

    test('rejects missing, malformed and invalid metadata', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _zip(<String, List<int>>{
            'nova/readme.txt': utf8.encode('no companion data here'),
          }),
        ),
        _importError('missing its JSON metadata'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(id: 'nova', frames: const <int>[1], jsonText: '{oops'),
        ),
        _importError('not valid JSON'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1],
            metadata: _companionJson(id: 'nova', frames: const <int>[1])
              ..remove('name'),
          ),
        ),
        _importError('Invalid companion metadata'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1],
            metadata: _companionJson(
              id: 'nova',
              frames: const <int>[1],
              render: 'video',
            ),
          ),
        ),
        _importError('unsupported "render"'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1],
            metadata: _companionJson(
              id: 'sassy',
              frames: const <int>[1],
            ),
          ),
        ),
        _importError('reserved'),
      );
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(root.listSync(), isEmpty);
    });

    test('accepts a manifest file with a different name', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed seed = await CompanionCatalogue.instance.importZip(
        _nestedZip(
          id: 'nova',
          name: 'Nova',
          frames: const <int>[1],
          jsonFileName: 'other.json',
        ),
      );
      expect(seed.id, 'nova');
      expect(
        File('${root.path}${Platform.pathSeparator}nova'
                '${Platform.pathSeparator}nova.json')
            .existsSync(),
        isTrue,
      );
      expect(seed.frameCount, 1);
    });

    test('imports a frames-only ZIP and builds runnable metadata', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final Uint8List zip = _zip(<String, List<int>>{
        '__MACOSX/._frame01.png': _png,
        'my_pack/frames/frame01.png': _png,
        'my_pack/frames/frame02.png': _png,
        'my_pack/icon.png': _png,
        'my_pack/notes.txt': utf8.encode('frames only'),
      });
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.id, 'my_pack');
      expect(seed.name, 'my pack');
      expect(seed.usedFrames, <int>[1, 2]);
      expect(seed.clip('idle').frames, <int>[1, 2]);
      expect(seed.clip('walk_side').frames, <int>[1, 2]);
      expect(seed.frameRect(1), isNotNull);
      expect(seed.frameRect(2), isNotNull);
      expect(seed.isImported, isTrue);
      expect(
        File('${root.path}${Platform.pathSeparator}my_pack'
                '${Platform.pathSeparator}my_pack.json')
            .existsSync(),
        isTrue,
      );
      expect(
        File('${root.path}${Platform.pathSeparator}my_pack'
                '${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame02.png')
            .existsSync(),
        isTrue,
      );
      // A simulated restart reloads the synthesized manifest.
      CompanionCatalogue.instance.resetForTesting();
      await CompanionCatalogue.instance.initialize(root: root);
      expect(
        CompanionCatalogue.instance.imported.single.id,
        'my_pack',
      );
      expect(CompanionCatalogue.instance.imported.single.frameCount, 2);
    });

    test('imports a Japanese Shimeji pack ZIP with its action clips', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final Uint8List zip = _zip(<String, List<int>>{
        'Dazai/conf/Actions.xml':
            utf8.encode(_shimejiActionsXml(japanese: true)),
        'Dazai/conf/Behavior.xml': utf8.encode(
          '<マスコット><行動リスト /></マスコット>',
        ),
        'Dazai/img/shime1.png': _png,
        'Dazai/img/shime2.png': _png,
        'Dazai/img/shime3.png': _png,
        'Dazai/img/shime11.png': _png,
        'Dazai/img/shime21.png': _png,
        'Dazai/img/icon.png': _png,
        'Dazai/Shimeji.exe': <int>[1, 2, 3],
      });
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.id, 'dazai');
      expect(seed.name, 'Dazai');
      expect(seed.source, 'Shimeji pack');
      expect(seed.previewFrame, 1);
      expect(seed.usedFrames, <int>[1, 2, 3, 11, 21]);
      expect(seed.clip('idle').frames, <int>[1]);
      expect(seed.clip('walk_side').frames, <int>[1, 2, 1, 3]);
      expect(seed.clip('walk_front').frames, <int>[1, 2, 1, 3]);
      expect(seed.clip('sit').frames, <int>[11]);
      expect(seed.clip('sleep').frames, <int>[21]);
      expect(seed.frameRect(1), isNotNull);
      expect(
        File('${seed.importedDirectory}${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame01.png')
            .existsSync(),
        isTrue,
      );
      // The 16x16 pack icon is not imported as a sprite frame.
      expect(
        File('${seed.importedDirectory}${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame04.png')
            .existsSync(),
        isFalse,
      );
      CompanionCatalogue.instance.resetForTesting();
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed reloaded =
          CompanionCatalogue.instance.imported.single;
      expect(reloaded.id, 'dazai');
      expect(reloaded.clip('walk_side').frames, <int>[1, 2, 1, 3]);
      expect(reloaded.clip('sleep').frames, <int>[21]);
    });

    test('imports an English Shimeji pack nested under img/Shimeji', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final Uint8List zip = _zip(<String, List<int>>{
        'Miku alt ver/conf/actions.xml':
            utf8.encode(_shimejiActionsXml(japanese: false)),
        'Miku alt ver/img/Shimeji/shime1.png': _png,
        'Miku alt ver/img/Shimeji/shime2.png': _png,
        'Miku alt ver/img/Shimeji/shime3.png': _png,
        'Miku alt ver/img/Shimeji/shime4.png': _png,
        'Miku alt ver/img/Shimeji/shime9.png': _png,
        'Miku alt ver/img/Shimeji/shime11.png': _png,
        'Miku alt ver/img/Shimeji/shime20.png': _png,
        'Miku alt ver/img/Shimeji/shime21.png': _png,
        'Miku alt ver/img/Shimeji/shime22.png': _png,
        'Miku alt ver/img/icon.png': _png,
      });
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.id, 'miku-alt-ver');
      expect(seed.name, 'Miku alt ver');
      expect(seed.clip('idle').frames, <int>[1]);
      expect(seed.clip('walk_side').frames, <int>[1, 2, 1, 3]);
      expect(seed.clip('sit').frames, <int>[11]);
      expect(seed.clip('sleep').frames, <int>[21]);
      expect(seed.clip('crawl').frames, <int>[20, 21]);
      expect(seed.clip('drag').frames, <int>[9]);
      expect(seed.clip('fall').frames, <int>[4]);
      expect(seed.clip('panic').frames, <int>[22]);
    });

    test('holds the squarest Pinched pose for stretched Shimeji frames',
        () async {
      await CompanionCatalogue.instance.initialize(root: root);
      const String xml = '<マスコット><動作リスト>'
          '<動作 名前="立つ"><アニメーション>'
          '<ポーズ 画像="/shime1.png" /></アニメーション></動作>'
          '<動作 名前="つままれる"><アニメーション>'
          '<ポーズ 画像="/shime9.png" /><ポーズ 画像="/shime7.png" />'
          '<ポーズ 画像="/shime8.png" /></アニメーション></動作>'
          '</動作リスト></マスコット>';
      final Uint8List zip = _zip(<String, List<int>>{
        'Miku alt ver/conf/動作.xml': utf8.encode(xml),
        'Miku alt ver/img/shime1.png': _pngSized(128, 128),
        'Miku alt ver/img/shime7.png': _pngSized(128, 128),
        'Miku alt ver/img/shime8.png': _pngSized(128, 128),
        // Stretched drag frame like the real Miku pack.
        'Miku alt ver/img/shime9.png': _pngSized(170, 128),
      });
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importZip(zip);
      expect(seed.clip('drag').frames, <int>[7]);
      expect(
        File('${seed.importedDirectory}${Platform.pathSeparator}frames'
                '${Platform.pathSeparator}frame09.png')
            .existsSync(),
        isTrue,
      );
    });

    test('imports loose Shimeji XML and PNG files without a ZIP', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed seed =
          await CompanionCatalogue.instance.importFiles(<String, Uint8List>{
        'Actions.xml': utf8.encode(_shimejiActionsXml(japanese: false)),
        'shime1.png': _png,
        'shime2.png': _png,
        'shime3.png': _png,
        'shime11.png': _png,
        'shime21.png': _png,
        'shime20.png': _png,
        'shime9.png': _png,
        'shime4.png': _png,
        'shime22.png': _png,
      });
      expect(seed.id, 'shimeji');
      expect(seed.name, 'Shimeji');
      expect(seed.source, 'Shimeji pack');
      expect(seed.clip('walk_side').frames, <int>[1, 2, 1, 3]);
    });

    test('removing an imported companion deletes its stored files', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed seed = await CompanionCatalogue.instance.importZip(
        _nestedZip(id: 'nova', name: 'Nova'),
      );
      final Directory stored = Directory(seed.importedDirectory!);
      expect(stored.existsSync(), isTrue);
      expect(await CompanionCatalogue.instance.remove('nova'), isTrue);
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(stored.existsSync(), isFalse);
      expect(await CompanionCatalogue.instance.remove('nova'), isFalse);
      expect(await CompanionCatalogue.instance.remove('../escape'), isFalse);
    });

    test('imports loose JSON and PNG files without a ZIP', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed manifestSeed =
          await CompanionCatalogue.instance.importFiles(<String, Uint8List>{
        'nova.json': utf8.encode(jsonEncode(
          _companionJson(id: 'nova', name: 'Nova', frames: const <int>[1, 2]),
        )),
        // Loose pickers lose the folder name, so frames arrive flat.
        'frame01.png': _png,
        'frame02.png': _png,
      });
      expect(manifestSeed.id, 'nova');
      expect(manifestSeed.name, 'Nova');
      expect(manifestSeed.usedFrames, <int>[1, 2]);

      final CompanionSeed frameSeed =
          await CompanionCatalogue.instance.importFiles(<String, Uint8List>{
        'frame01.png': _png,
        'frame02.png': _png,
      }, fallbackName: 'loose_pack');
      expect(frameSeed.id, 'loose_pack');
      expect(frameSeed.frameCount, 2);

      // The no-ZIP picker also accepts a single ZIP file.
      final CompanionSeed zipSeed =
          await CompanionCatalogue.instance.importFiles(<String, Uint8List>{
        'pack.zip': _nestedZip(
          id: 'fromzip',
          name: 'From Zip',
          frames: const <int>[1],
        ),
      });
      expect(zipSeed.id, 'fromzip');
      expect(
        CompanionCatalogue.instance.imported
            .map((CompanionSeed seed) => seed.id)
            .toList(),
        <String>['fromzip', 'nova', 'loose_pack'],
      );
    });

    test('rejects multiple manifests, missing frames and non-PNG frames',
        () async {
      await CompanionCatalogue.instance.initialize(root: root);
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1],
            extra: <String, List<int>>{
              'nova/second.json': utf8.encode(jsonEncode(
                _companionJson(
                  id: 'second',
                  name: 'Second',
                  frames: const <int>[1],
                ),
              )),
            },
          ),
        ),
        _importError('more than one companion JSON'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1, 2],
            omitFrames: const <int>{2},
          ),
        ),
        _importError('missing frame 2'),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            frames: const <int>[1],
            frameBytes: utf8.encode('not a png'),
          ),
        ),
        _importError('not a valid PNG'),
      );
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(root.listSync(), isEmpty);
    });

    test('an invalid re-import leaves the existing companion intact', () async {
      await CompanionCatalogue.instance.initialize(root: root);
      await CompanionCatalogue.instance.importZip(
        _nestedZip(
          id: 'nova',
          name: 'Nova',
          frames: const <int>[1, 2],
        ),
      );
      await expectLater(
        CompanionCatalogue.instance.importZip(
          _nestedZip(
            id: 'nova',
            name: 'Broken',
            frames: const <int>[1, 2],
            omitFrames: const <int>{2},
          ),
        ),
        _importError('missing frame 2'),
      );
      expect(CompanionCatalogue.instance.imported.single.name, 'Nova');
      expect(
        File('${root.path}/nova/frames/frame02.png').existsSync(),
        isTrue,
      );
    });
  });

  group('imported companion UI', () {
    testWidgets('Add companion imports, auto-selects and renders previews',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final AppSettingsController settings = await testSettings();
      final Uint8List zip = _nestedZip(id: 'nova', name: 'Nova');

      await tester.pumpWidget(
        testApp(
          SenpaiScreen(pickZip: () async => zip),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 companions'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('companion-add-button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('companion-add-button')),
      );
      await tester.pumpAndSettle();

      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        'nova',
      );
      expect(find.text('Nova imported and summoned.'), findsOneWidget);
      expect(find.text('4 companions'), findsOneWidget);
      expect(find.text('Imported'), findsWidgets);

      final Finder previews = find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image &&
            widget.image is ResizeImage &&
            (widget.image as ResizeImage).imageProvider is FileImage,
      );
      expect(previews, findsWidgets);
      final FileImage provider = _importedFileProvider(
        (tester.widget<Image>(previews.first)).image,
      );
      expect(provider.file.path, contains('${Platform.pathSeparator}nova'));
      expect(provider.file.path, endsWith('frame01.png'));
      expect(provider.file.existsSync(), isTrue);

      await scrollUntilFound(
        tester,
        find.byKey(const ValueKey<String>('companion-card-nova')),
        const ValueKey<String>('senpai-screen'),
      );
      expect(
        find.byKey(const ValueKey<String>('companion-card-nova')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Add files imports loose frames without a ZIP', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SenpaiScreen(
            pickFiles: () async => <String, Uint8List>{
              'frame01.png': _png,
              'frame02.png': _png,
            },
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      final Finder button = find.byKey(
        const ValueKey<String>('companion-add-files-button'),
      );
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.textContaining('imported and summoned.'), findsOneWidget);
      expect(find.text('4 companions'), findsOneWidget);
      expect(CompanionCatalogue.instance.imported.single.frameCount, 2);
      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        CompanionCatalogue.instance.imported.single.id,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Add companion reports an invalid ZIP without selecting it',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SenpaiScreen(
            pickZip: () async => Uint8List.fromList(utf8.encode('not a zip')),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('companion-add-button')),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Import failed:'), findsOneWidget);
      expect(find.textContaining('Not a valid companion ZIP'), findsOneWidget);
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        '',
      );
      expect(find.text('3 companions'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('imported companion card deletes after confirmation', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final AppSettingsController settings = await testSettings();
      await CompanionCatalogue.instance.importZip(
        _nestedZip(id: 'nova', name: 'Nova'),
      );
      settings.setPrefString(CompanionLibrary.activeKey, 'nova');
      await tester.pumpWidget(
        testApp(SenpaiScreen(pickZip: () async => null), settings),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('companion-delete-sassy')),
        findsNothing,
      );
      final Finder deleteButton =
          find.byKey(const ValueKey<String>('companion-delete-nova'));
      await scrollUntilFound(
        tester,
        deleteButton,
        const ValueKey<String>('senpai-screen'),
      );
      expect(deleteButton, findsOneWidget);

      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(find.text('Delete Nova?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(CompanionCatalogue.instance.imported.length, 1);

      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('companion-delete-confirm')),
      );
      await tester.pumpAndSettle();

      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(find.text('Nova deleted.'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('companion-card-nova')),
          findsNothing);
      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        'sassy',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Add companion imports a Shimeji ZIP and can delete it', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final AppSettingsController settings = await testSettings();
      final Uint8List zip = _zip(<String, List<int>>{
        'Dazai/conf/Actions.xml':
            utf8.encode(_shimejiActionsXml(japanese: true)),
        'Dazai/img/shime1.png': _png,
        'Dazai/img/shime2.png': _png,
        'Dazai/img/shime3.png': _png,
        'Dazai/img/shime11.png': _png,
        'Dazai/img/shime21.png': _png,
      });
      await tester.pumpWidget(
        testApp(SenpaiScreen(pickZip: () async => zip), settings),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('companion-add-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dazai imported and summoned.'), findsOneWidget);
      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        'dazai',
      );
      expect(find.text('4 companions'), findsOneWidget);
      final Finder deleteButton =
          find.byKey(const ValueKey<String>('companion-delete-dazai'));
      await scrollUntilFound(
        tester,
        deleteButton,
        const ValueKey<String>('senpai-screen'),
      );
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('companion-delete-confirm')),
      );
      await tester.pumpAndSettle();
      expect(CompanionCatalogue.instance.imported, isEmpty);
      expect(
        settings.getPref<String>(CompanionLibrary.activeKey, ''),
        'sassy',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('imported companion draws in the overlay and settings preview',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      await CompanionCatalogue.instance.initialize(root: root);
      final CompanionSeed seed = await CompanionCatalogue.instance.importZip(
        _nestedZip(id: 'nova', name: 'Nova', frames: const <int>[1, 2]),
      );
      final AppSettingsController settings = await testSettings();
      settings.setPrefString(CompanionLibrary.activeKey, seed.id);
      final CompanionLibrary library = CompanionLibrary(settings: settings);

      await tester.pumpWidget(
        testApp(
          CompanionStage(
            library: library,
            active: true,
            motionEnabled: false,
            settings: settings,
          ),
          settings,
        ),
      );
      await tester.pump();
      final Finder sprite =
          find.byKey(const ValueKey<String>('companion-sprite'));
      expect(sprite, findsOneWidget);
      final Image spriteImage = tester.widget<Image>(
        find.descendant(of: sprite, matching: find.byType(Image)),
      );
      final FileImage spriteFile = _importedFileProvider(spriteImage.image);
      expect(spriteFile.file.path, contains('${Platform.pathSeparator}nova'));
      expect(spriteFile.file.path, endsWith('frame01.png'));
      expect(spriteFile.file.existsSync(), isTrue);

      await tester.pumpWidget(
        testApp(const CompanionArtworkScreen(), settings),
      );
      await tester.pumpAndSettle();
      final Finder preview =
          find.byKey(const ValueKey<String>('companion-preview'));
      expect(preview, findsOneWidget);
      final Image previewImage = tester.widget<Image>(
        find.descendant(of: preview, matching: find.byType(Image)).first,
      );
      final FileImage previewFile = _importedFileProvider(previewImage.image);
      expect(previewFile.file.path, endsWith('frame01.png'));
      expect(find.textContaining('4 companions'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('player lock and videos button', () {
    test('lock is on by default and persists when disabled', () async {
      final AppSettingsController settings = await testSettings();
      expect(PlayerSettings.lockControls(settings), isTrue);
      settings.setPrefBool('player.lock', false);
      expect(PlayerSettings.lockControls(settings), isFalse);
      settings.setPrefBool('player.lock', true);
      expect(PlayerSettings.lockControls(settings), isTrue);
    });

    testWidgets('no-source player shows no lock button', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('No video source'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('lock overlay is hidden when the preference is off', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefBool('player.lock', false);
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('lock button rides the auto-hiding controls', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('player-lock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);

      // While playing, the lock button disappears with the rest of the chrome.
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);

      // Tapping the picture brings the controls and the lock button back.
      final Size screen = tester.getSize(find.byType(LocalVideoPlayerScreen));
      final Offset center = Offset(screen.width / 2, screen.height / 2);
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-lock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
        'locking hides controls and unlock, blocks gestures and restores',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('local-video-player')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('player-lock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('player-play')), findsOneWidget);
      final Offset lockCenter =
          tester.getCenter(find.byKey(const ValueKey<String>('player-lock')));
      final Size screen = tester.getSize(find.byType(LocalVideoPlayerScreen));
      expect(lockCenter.dx, lessThan(screen.width * 0.2));
      expect(
        (lockCenter.dy - screen.height / 2).abs(),
        lessThan(2),
      );

      // Locking hides every control; only the unlock escape hatch remains.
      await tester.tap(find.byKey(const ValueKey<String>('player-lock')));
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-play')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsOneWidget,
      );

      // The unlock button fades away too, then a tap surfaces it briefly.
      await tester.pump(const Duration(seconds: 5));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsNothing,
      );
      final Offset center = Offset(screen.width / 2, screen.height / 2);
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-play')), findsNothing);

      // Drags stay blocked while locked and do not surface chrome.
      await tester.dragFrom(center, const Offset(120, 0));
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);

      // Unlock restores the chrome, which then auto-hides again.
      await tester.tap(find.byKey(const ValueKey<String>('player-unlock')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('player-lock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('player-play')), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('second tap hides controls and unlock immediately', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();
      final Size screen = tester.getSize(find.byType(LocalVideoPlayerScreen));
      final Offset center = Offset(screen.width / 2, screen.height / 2);

      // Controls are showing; one more tap hides them right away instead of
      // waiting for the auto-hide timer.
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);

      // Tap once to show, then tap again quickly to hide again.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey<String>('player-back')), findsOneWidget);
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey<String>('player-back')), findsNothing);

      // Lock, surface the unlock button, then hide it with a second tap.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey<String>('player-lock')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsOneWidget,
      );
      final Offset unlockCenter = tester.getCenter(
        find.byKey(const ValueKey<String>('player-unlock')),
      );
      expect(unlockCenter.dx, lessThan(screen.width * 0.2));
      expect((unlockCenter.dy - screen.height / 2).abs(), lessThan(2));

      // Unlock is visible (from locking); one tap on the picture hides it.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsNothing,
      );
      // Tap to surface it, then tap again to hide immediately.
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsOneWidget,
      );
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('lock button stays tappable on short landscape screens', (
      WidgetTester tester,
    ) async {
      // Real phones in landscape are only ~390 logical pixels tall, so the
      // bottom bar reaches up into the left-middle lock button. Tapping at
      // the painted position must still reach the lock, not the bottom bar.
      tester.view.physicalSize = const Size(2532, 1170);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(const LocalVideoPlayerScreen(), settings),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();

      final Finder lock = find.byKey(const ValueKey<String>('player-lock'));
      expect(lock, findsOneWidget);
      final Size screen = tester.getSize(find.byType(LocalVideoPlayerScreen));
      expect(screen.height, lessThan(420));
      final Offset lockCenter = tester.getCenter(lock);

      await tester.tapAt(lockCenter);
      await tester.pump();
      expect(find.byKey(const ValueKey<String>('player-lock')), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('player-unlock')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('videos button opens the episode panel even for one video', (
      WidgetTester tester,
    ) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const LocalVideoPlayerScreen(
            episodes: <PlayerEpisode>[
              PlayerEpisode(number: 1, name: 'Pilot'),
            ],
            currentEpisode: 1,
          ),
          settings,
        ),
      );
      await tester.pump();
      final LocalVideoPlayerScreenState state = tester.state(
        find.byType(LocalVideoPlayerScreen),
      );
      state.debugShowPlayerChrome(_FakePlayer());
      await tester.pump();

      final Finder button =
          find.byKey(const ValueKey<String>('player-episodes'));
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('player-episodes-panel')),
        findsOneWidget,
      );
      expect(find.text('Episodes'), findsOneWidget);
      expect(find.text('1 videos'), findsOneWidget);
      expect(find.text('Pilot'), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey<String>('player-episodes-close')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('player-episodes-panel')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
