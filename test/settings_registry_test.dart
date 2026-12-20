import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/settings_registry.dart';

/// CR-43 static audit.
///
/// The Settings UI may only write keys that the registry marks wired, and a
/// wired key must have at least one non-Settings reader. Removed keys must not
/// reappear as stored-only rows.
void main() {
  final RegExp keyPattern = RegExp(
    r"'((?:player|reader|app)\.[A-Za-z0-9_.]+)'",
  );

  String readAll(Directory directory, {bool recursive = true}) {
    final StringBuffer buffer = StringBuffer();
    for (final FileSystemEntity entity in directory.listSync(
      recursive: recursive,
      followLinks: false,
    )) {
      if (entity is File && entity.path.endsWith('.dart')) {
        buffer.writeln(File(entity.path).readAsStringSync());
      }
    }
    return buffer.toString();
  }

  test('registry keys are unique', () {
    final Set<String> seen = <String>{};
    for (final SettingSpec spec in SettingsRegistry.entries) {
      expect(seen.add(spec.key), isTrue, reason: 'Duplicate ${spec.key}');
      expect(spec.surface.isNotEmpty, isTrue);
    }
  });

  test('settings screens only write wired registry keys', () {
    final Directory settings = Directory('lib/features/settings');
    final String source = readAll(settings);
    final Set<String> used = <String>{
      for (final RegExpMatch match in keyPattern.allMatches(source))
        match.group(1)!,
    };
    expect(used, isNotEmpty);
    for (final String key in used) {
      final SettingSpec? spec = SettingsRegistry.byKey(key);
      expect(spec, isNotNull, reason: '$key is written but not registered');
      expect(
        spec!.status,
        SettingStatus.wired,
        reason: '$key is removed but still rendered',
      );
    }
  });

  test('removed keys never appear in the Settings UI', () {
    final Directory settings = Directory('lib/features/settings');
    final String source = readAll(settings);
    for (final SettingSpec spec in SettingsRegistry.removed) {
      expect(
        source.contains("'${spec.key}'"),
        isFalse,
        reason: '${spec.key} is removed but still in Settings',
      );
    }
  });

  test('every wired key has a non-Settings reader', () {
    final Directory lib = Directory('lib');
    final List<String> files = <String>[
      for (final FileSystemEntity entity in lib.listSync(
        recursive: true,
        followLinks: false,
      ))
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            !entity.path
                .contains('features${Platform.pathSeparator}settings') &&
            !entity.path.endsWith('settings_registry.dart'))
          entity.path,
    ];
    final String runtime = <String>[
      for (final String path in files) File(path).readAsStringSync(),
    ].join('\n');
    for (final SettingSpec spec in SettingsRegistry.wired) {
      expect(
        runtime.contains("'${spec.key}'"),
        isTrue,
        reason: '${spec.key} has no runtime reader',
      );
    }
  });
}
