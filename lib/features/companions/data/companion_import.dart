import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

import 'companion_models.dart';
import 'companion_seed.dart';

/// User-facing failure while validating or importing a companion ZIP.
class CompanionImportException implements Exception {
  const CompanionImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Validated companion metadata, ready to become a [CompanionSeed].
@immutable
class CompanionMetadata {
  const CompanionMetadata({
    required this.id,
    required this.name,
    required this.source,
    required this.tagline,
    required this.accent,
    required this.order,
    required this.canvas,
    required this.previewFrame,
    required this.clips,
    required this.poseLabels,
    required this.eyes,
    required this.frameRects,
    required this.art,
    required this.skin,
    required this.lash,
  });

  final String id;
  final String name;
  final String source;
  final String tagline;
  final int accent;
  final int order;
  final int canvas;
  final int previewFrame;
  final Map<String, CompanionClip> clips;
  final Map<String, String> poseLabels;
  final Map<int, List<CompanionEye>> eyes;
  final Map<int, CompanionRect> frameRects;
  final String art;
  final int skin;
  final int lash;

  /// Every distinct frame used by a clip, plus the gallery preview.
  List<int> get usedFrames {
    final Set<int> frames = <int>{};
    for (final CompanionClip clip in clips.values) {
      frames.addAll(clip.frames);
    }
    frames.add(previewFrame);
    return frames.toList()..sort();
  }

  CompanionSeed toSeed({String? importedDirectory}) => CompanionSeed(
        id: id,
        name: name,
        source: source,
        tagline: tagline,
        accent: accent,
        order: order,
        canvas: canvas,
        previewFrame: previewFrame,
        frameCount: usedFrames.length,
        clips: clips,
        poseLabels: poseLabels,
        eyes: eyes,
        frameRects: frameRects,
        skin: skin,
        lash: lash,
        importedDirectory: importedDirectory,
      );
}

/// A fully validated companion package: metadata plus referenced PNG frames.
@immutable
class CompanionPackage {
  const CompanionPackage({
    required this.metadata,
    required this.jsonBytes,
    required this.frames,
  });

  final CompanionMetadata metadata;
  final Uint8List jsonBytes;
  final Map<int, Uint8List> frames;

  CompanionSeed toSeed({String? importedDirectory}) =>
      metadata.toSeed(importedDirectory: importedDirectory);
}

const int _kMaxEntries = 2000;
const int _kMaxTotalBytes = 64 * 1024 * 1024;
const int _kMaxEntryBytes = 16 * 1024 * 1024;
const int _kMaxFrame = 9999;
final RegExp _kCompanionIdPattern = RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$');

Never _schemaError(String detail) =>
    throw CompanionImportException('Invalid companion metadata: $detail');

Map<String, dynamic> _asMap(Object? value, String field) {
  if (value is! Map) _schemaError('"$field" must be an object.');
  final Map<String, dynamic> result = <String, dynamic>{};
  for (final MapEntry<Object?, Object?> entry in value.entries) {
    final Object? key = entry.key;
    if (key is! String) _schemaError('"$field" keys must be strings.');
    result[key] = entry.value;
  }
  return result;
}

String _requiredString(
  Map<String, dynamic> map,
  String key, {
  int maxLength = 160,
}) {
  final Object? value = map[key];
  if (value is! String || value.trim().isEmpty) {
    _schemaError('"$key" is required and must be a non-empty string.');
  }
  final String trimmed = value.trim();
  if (trimmed.length > maxLength) _schemaError('"$key" is too long.');
  return trimmed;
}

String _optionalString(
  Map<String, dynamic> map,
  String key, {
  int maxLength = 200,
}) {
  final Object? value = map[key];
  if (value == null) return '';
  if (value is! String) _schemaError('"$key" must be a string.');
  final String trimmed = value.trim();
  if (trimmed.length > maxLength) _schemaError('"$key" is too long.');
  return trimmed;
}

double _finiteNumber(Object? value, String field, {bool integer = false}) {
  if (value is! num || !value.isFinite) {
    _schemaError('"$field" must be a finite number.');
  }
  if (integer && value != value.roundToDouble()) {
    _schemaError('"$field" must be a whole number.');
  }
  return value.toDouble();
}

int _parseColor(Object? value, String field) {
  if (value is! String) {
    _schemaError('"$field" must be a #RRGGBB colour.');
  }
  final RegExpMatch? six =
      RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(value.trim());
  if (six != null) {
    return 0xFF000000 | int.parse(six.group(1)!, radix: 16);
  }
  final RegExpMatch? eight =
      RegExp(r'^#([0-9a-fA-F]{8})$').firstMatch(value.trim());
  if (eight != null) return int.parse(eight.group(1)!, radix: 16);
  _schemaError('"$field" must be a #RRGGBB colour.');
}

/// Parses and validates one companion JSON document.
CompanionMetadata parseCompanionMetadata(Uint8List jsonBytes) {
  Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(jsonBytes));
  } catch (_) {
    throw const CompanionImportException(
      'Companion JSON is not valid JSON.',
    );
  }
  if (decoded is! Map) {
    _schemaError('the root must be a JSON object.');
  }
  final Map<String, dynamic> map = _asMap(decoded, 'manifest');

  final String id = _requiredString(map, 'id', maxLength: 64);
  if (!_kCompanionIdPattern.hasMatch(id)) {
    _schemaError(
      '"id" must use lowercase letters, digits, "_" or "-" and be at most '
      '64 characters.',
    );
  }
  for (final CompanionSeed builtIn in kCompanions) {
    if (builtIn.id == id) {
      throw CompanionImportException(
        'Companion id "$id" is reserved for a built-in companion.',
      );
    }
  }

  final String name = _requiredString(map, 'name', maxLength: 80);
  final String source = _optionalString(map, 'source');
  final String tagline = _optionalString(map, 'tagline');
  final int accent = _parseColor(map['accent'], 'accent');

  int order = 100;
  final Object? rawOrder = map['order'];
  if (rawOrder != null) {
    final double numeric = _finiteNumber(rawOrder, 'order', integer: true);
    if (numeric < -100000 || numeric > 100000) {
      _schemaError('"order" is out of range.');
    }
    order = numeric.round();
  }

  final Object? rawRender = map['render'];
  if (rawRender != null &&
      (rawRender is! String || rawRender.trim() != 'sprite')) {
    _schemaError('unsupported "render" value; only "sprite" is supported.');
  }

  final Object? rawCanvas = map['canvas_h'];
  double? topCanvas;
  if (rawCanvas != null) topCanvas = _finiteNumber(rawCanvas, 'canvas_h');

  final Object? rawScale = map['scale'];
  if (rawScale != null) {
    final double scale = _finiteNumber(rawScale, 'scale');
    if (scale <= 0 || scale > 10) _schemaError('"scale" is out of range.');
  }

  final Map<String, dynamic> frameAnim = _asMap(
    map['frame_anim'],
    'frame_anim',
  );

  double canvasValue = topCanvas ?? 144;
  final Object? rawCanvasAnim = frameAnim['canvas'];
  if (rawCanvasAnim != null) {
    canvasValue = _finiteNumber(rawCanvasAnim, 'frame_anim.canvas');
  }
  if (canvasValue < 16 ||
      canvasValue > 2048 ||
      canvasValue != canvasValue.roundToDouble()) {
    _schemaError('the sprite canvas must be a whole number between 16 and '
        '2048.');
  }
  final int canvas = canvasValue.round();

  String art = '';
  final Object? rawArt = frameAnim['art'] ?? map['art'];
  if (rawArt != null) {
    if (rawArt is! String) _schemaError('"art" must be a string.');
    final List<String> segments = rawArt
        .replaceAll(r'\', '/')
        .split('/')
        .where((String segment) => segment.isNotEmpty)
        .toList();
    for (final String segment in segments) {
      if (segment == '.' || segment == '..' || segment.contains(':')) {
        _schemaError('"art" contains an unsafe folder path.');
      }
    }
    art = segments.join('/');
  }

  final Map<String, CompanionClip> clips =
      _parseClips(frameAnim['clips']);
  final Map<int, CompanionRect> frameRects =
      _parseRects(frameAnim['rects']);

  int previewFrame = _minimumClipFrame(clips);
  final Object? rawPreview = map['preview_frame'];
  if (rawPreview != null) {
    final double value =
        _finiteNumber(rawPreview, 'preview_frame', integer: true);
    if (value < 1 || value > _kMaxFrame) {
      _schemaError('"preview_frame" is out of range.');
    }
    previewFrame = value.round();
  }
  if (previewFrame < 1 || previewFrame > _kMaxFrame) {
    _schemaError('the preview frame is out of range.');
  }

  final Set<int> usedFrames = <int>{
    for (final CompanionClip clip in clips.values) ...clip.frames,
    previewFrame,
  };
  for (final int frame in usedFrames) {
    if (!frameRects.containsKey(frame)) {
      _schemaError('"frame_anim.rects" is missing frame $frame.');
    }
  }

  final Map<String, String> poseLabels =
      _parsePoseLabels(map['pose_labels']);
  final Map<int, List<CompanionEye>> eyes =
      _parseEyes(frameAnim['eyes']);

  int skin = 0xFFFDEAE4;
  final int lash = 0xFF5A3542;
  final Object? rawColors = map['colors'];
  if (rawColors is Map) {
    final Object? skinColor = rawColors['skin'];
    if (skinColor is String &&
        RegExp(r'^#([0-9a-fA-F]{6})$').hasMatch(skinColor.trim())) {
      skin = _parseColor(skinColor, 'colors.skin');
    }
  }

  return CompanionMetadata(
    id: id,
    name: name,
    source: source,
    tagline: tagline,
    accent: accent,
    order: order,
    canvas: canvas,
    previewFrame: previewFrame,
    clips: clips,
    poseLabels: poseLabels,
    eyes: eyes,
    frameRects: frameRects,
    art: art,
    skin: skin,
    lash: lash,
  );
}

int _minimumClipFrame(Map<String, CompanionClip> clips) {
  int? minimum;
  for (final CompanionClip clip in clips.values) {
    for (final int frame in clip.frames) {
      if (minimum == null || frame < minimum) minimum = frame;
    }
  }
  return minimum ?? 1;
}

Map<String, CompanionClip> _parseClips(Object? raw) {
  final Map<String, dynamic> map = _asMap(raw, 'frame_anim.clips');
  if (map.isEmpty) _schemaError('"frame_anim.clips" must not be empty.');
  final Map<String, CompanionClip> result = <String, CompanionClip>{};
  for (final MapEntry<String, dynamic> entry in map.entries) {
    if (entry.key.isEmpty || entry.key.length > 64) {
      _schemaError('clip names must be short and non-empty.');
    }
    final Map<String, dynamic> clip =
        _asMap(entry.value, 'frame_anim.clips.${entry.key}');
    final Object? rawFrames = clip['frames'];
    if (rawFrames is! List || rawFrames.isEmpty) {
      _schemaError('clip "${entry.key}" needs at least one frame.');
    }
    final List<int> frames = <int>[];
    for (final Object? rawFrame in rawFrames) {
      if (rawFrame is! int || rawFrame < 1 || rawFrame > _kMaxFrame) {
        _schemaError('clip "${entry.key}" has an invalid frame number.');
      }
      frames.add(rawFrame);
    }
    final double fps =
        _finiteNumber(clip['fps'], 'frame_anim.clips.${entry.key}.fps');
    if (fps <= 0 || fps > 240) {
      _schemaError('clip "${entry.key}" has an invalid fps.');
    }
    final Object? rawHold = clip['hold'];
    if (rawHold != null && rawHold is! bool) {
      _schemaError('clip "${entry.key}" hold must be true or false.');
    }
    double scale = 1.0;
    final Object? rawScale = clip['scale'];
    if (rawScale != null) {
      scale = _finiteNumber(rawScale, 'frame_anim.clips.${entry.key}.scale');
      if (scale <= 0 || scale > 10) {
        _schemaError('clip "${entry.key}" scale is out of range.');
      }
    }
    double y = 0.0;
    final Object? rawY = clip['y'];
    if (rawY != null) {
      y = _finiteNumber(rawY, 'frame_anim.clips.${entry.key}.y');
      if (y.abs() > 1000) {
        _schemaError('clip "${entry.key}" offset is out of range.');
      }
    }
    result[entry.key] = CompanionClip(
      frames: List<int>.unmodifiable(frames),
      fps: fps,
      hold: rawHold == true,
      scale: scale,
      y: y,
    );
  }
  if (!result.containsKey('idle')) {
    _schemaError('"frame_anim.clips" must contain an "idle" clip.');
  }
  return Map<String, CompanionClip>.unmodifiable(result);
}

Map<int, CompanionRect> _parseRects(Object? raw) {
  final Map<String, dynamic> map = _asMap(raw, 'frame_anim.rects');
  final Map<int, CompanionRect> result = <int, CompanionRect>{};
  for (final MapEntry<String, dynamic> entry in map.entries) {
    final int? frame = int.tryParse(entry.key);
    if (frame == null || frame < 1 || frame > _kMaxFrame) {
      _schemaError('"frame_anim.rects" has an invalid frame key.');
    }
    final Object? rawRect = entry.value;
    if (rawRect is! List || rawRect.length != 4) {
      _schemaError('"frame_anim.rects.$frame" must have four numbers.');
    }
    final List<double> values = <double>[
      for (int index = 0; index < 4; index++)
        _finiteNumber(rawRect[index], 'frame_anim.rects.$frame[$index]'),
    ];
    if (values[2] <= 0 || values[3] <= 0) {
      _schemaError('"frame_anim.rects.$frame" must have a positive size.');
    }
    result[frame] = CompanionRect(
      values[0],
      values[1],
      values[2],
      values[3],
    );
  }
  return Map<int, CompanionRect>.unmodifiable(result);
}

Map<String, String> _parsePoseLabels(Object? raw) {
  if (raw == null) return const <String, String>{};
  final Map<String, dynamic> map = _asMap(raw, 'pose_labels');
  final Map<String, String> result = <String, String>{};
  for (final MapEntry<String, dynamic> entry in map.entries) {
    if (entry.key.isEmpty || entry.key.length > 64) {
      _schemaError('"pose_labels" keys must be short and non-empty.');
    }
    if (entry.value is! String || entry.value.length > 80) {
      _schemaError('"pose_labels.${entry.key}" must be a short string.');
    }
    result[entry.key] = entry.value as String;
  }
  return Map<String, String>.unmodifiable(result);
}

Map<int, List<CompanionEye>> _parseEyes(Object? raw) {
  if (raw == null) return const <int, List<CompanionEye>>{};
  final Map<String, dynamic> map = _asMap(raw, 'frame_anim.eyes');
  final Map<int, List<CompanionEye>> result = <int, List<CompanionEye>>{};
  for (final MapEntry<String, dynamic> entry in map.entries) {
    final int? frame = int.tryParse(entry.key);
    if (frame == null || frame < 1 || frame > _kMaxFrame) {
      _schemaError('"frame_anim.eyes" has an invalid frame key.');
    }
    final Object? rawBoxes = entry.value;
    if (rawBoxes is! List) {
      _schemaError('"frame_anim.eyes.$frame" must be a list.');
    }
    final List<CompanionEye> boxes = <CompanionEye>[];
    for (final Object? rawBox in rawBoxes) {
      if (rawBox is! List || rawBox.length != 4) {
        _schemaError('"frame_anim.eyes.$frame" boxes need four numbers.');
      }
      final List<double> values = <double>[
        for (int index = 0; index < 4; index++)
          _finiteNumber(rawBox[index], 'frame_anim.eyes.$frame[$index]'),
      ];
      if (values[2] <= 0 || values[3] <= 0) {
        _schemaError('"frame_anim.eyes.$frame" boxes need a positive size.');
      }
      boxes.add(CompanionEye(values[0], values[1], values[2], values[3]));
    }
    result[frame] = List<CompanionEye>.unmodifiable(boxes);
  }
  return Map<int, List<CompanionEye>>.unmodifiable(result);
}

/// PNG signature plus IHDR marker check used before accepting a frame.
bool isCompanionPng(Uint8List bytes) {
  return bytes.length >= 33 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A &&
      bytes[12] == 0x49 &&
      bytes[13] == 0x48 &&
      bytes[14] == 0x44 &&
      bytes[15] == 0x52;
}

String? _normalizeZipPath(String raw) {
  if (raw.isEmpty || raw.contains('\u0000')) {
    throw CompanionImportException('Unsafe path in companion ZIP: "$raw".');
  }
  final String path = raw.replaceAll(r'\', '/');
  if (path.startsWith('/') || RegExp(r'^[A-Za-z]:').hasMatch(path)) {
    throw CompanionImportException('Unsafe path in companion ZIP: "$raw".');
  }
  final List<String> segments = <String>[];
  for (final String segment in path.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') {
      throw CompanionImportException('Unsafe path in companion ZIP: "$raw".');
    }
    segments.add(segment);
  }
  if (segments.isEmpty) return null;
  return segments.join('/');
}

Uint8List _readZipEntry(ArchiveFile file, String path) {
  final Uint8List? bytes;
  try {
    bytes = file.readBytes();
  } catch (_) {
    throw const CompanionImportException(
      'Not a valid companion ZIP: the archive is corrupted.',
    );
  }
  if (bytes == null) {
    throw CompanionImportException(
      'Not a valid companion ZIP: could not read "$path".',
    );
  }
  return bytes;
}

/// Validates loose companion files (for example a JSON manifest and PNG
/// frames picked without a ZIP) entirely in memory before anything is saved.
CompanionPackage parseCompanionFiles(
  Map<String, Uint8List> files, {
  String? fallbackName,
}) {
  if (files.isEmpty) {
    throw const CompanionImportException(
      'No companion files were selected.',
    );
  }
  final Map<String, Uint8List> entries = <String, Uint8List>{};
  int totalBytes = 0;
  for (final MapEntry<String, Uint8List> entry in files.entries) {
    final String? path = _normalizeZipPath(entry.key);
    if (path == null) continue;
    final Uint8List bytes = entry.value;
    if (bytes.length > _kMaxEntryBytes) {
      throw CompanionImportException(
        'Companion file "$path" is too large.',
      );
    }
    totalBytes += bytes.length;
    if (totalBytes > _kMaxTotalBytes) {
      throw const CompanionImportException('Companion files are too large.');
    }
    if (_isIgnoredCompanionPath(path)) continue;
    if (entries.length >= _kMaxEntries) {
      throw const CompanionImportException('Too many companion files.');
    }
    if (entries.containsKey(path)) {
      throw CompanionImportException(
        'Duplicate companion file: "$path".',
      );
    }
    entries[path] = bytes;
  }
  if (entries.isEmpty) {
    throw const CompanionImportException(
      'No usable companion files were selected.',
    );
  }
  if (entries.length == 1) {
    final MapEntry<String, Uint8List> only = entries.entries.first;
    if (only.key.toLowerCase().endsWith('.zip')) {
      return parseCompanionZip(only.value);
    }
  }
  return _parseCompanionEntries(entries, fallbackName: fallbackName);
}

/// Validates a user-supplied companion ZIP entirely in memory before any file
/// is written to app-private storage.
CompanionPackage parseCompanionZip(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw const CompanionImportException('The selected file is empty.');
  }
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: true);
  } catch (error) {
    final String lower = error.toString().toLowerCase();
    if (lower.contains('password') || lower.contains('encrypt')) {
      throw const CompanionImportException(
        'Encrypted companion ZIPs are not supported.',
      );
    }
    throw const CompanionImportException(
      'Not a valid companion ZIP: the file is corrupted or not a ZIP archive.',
    );
  }
  if (archive.files.length > _kMaxEntries) {
    throw const CompanionImportException(
      'Companion ZIP has too many entries.',
    );
  }

  final Map<String, Uint8List> entries = <String, Uint8List>{};
  int declaredBytes = 0;
  for (final ArchiveFile file in archive.files) {
    if (file.isSymbolicLink) {
      throw const CompanionImportException(
        'Companion ZIP contains an unsupported symbolic link.',
      );
    }
    final String? path = _normalizeZipPath(file.name);
    if (file.isDirectory) continue;
    if (path == null) {
      throw CompanionImportException(
        'Unsafe path in companion ZIP: "${file.name}".',
      );
    }
    final int size = file.size;
    if (size > _kMaxEntryBytes) {
      throw CompanionImportException(
        'Companion ZIP entry "$path" is too large.',
      );
    }
    declaredBytes += size;
    if (declaredBytes > _kMaxTotalBytes) {
      throw const CompanionImportException('Companion ZIP is too large.');
    }
    if (entries.containsKey(path)) {
      throw CompanionImportException(
        'Companion ZIP contains duplicate entries: "$path".',
      );
    }
    if (_isIgnoredCompanionPath(path)) continue;
    entries[path] = _readZipEntry(file, path);
  }
  if (entries.isEmpty) {
    throw const CompanionImportException(
      'Companion ZIP is empty or missing its companion files.',
    );
  }
  return _parseCompanionEntries(entries);
}

bool _isIgnoredCompanionPath(String path) => path
    .split('/')
    .where((String segment) => segment.isNotEmpty)
    .any(_isIgnoredSegment);

bool _isIgnoredSegment(String segment) =>
    segment == '__MACOSX' || segment.startsWith('.');

CompanionPackage _parseCompanionEntries(
  Map<String, Uint8List> files, {
  String? fallbackName,
}) {
  final List<String> jsonPaths = files.keys
      .where((String path) => path.toLowerCase().endsWith('.json'))
      .toList()
    ..sort((String a, String b) {
      final int depthA = '/'.allMatches(a).length;
      final int depthB = '/'.allMatches(b).length;
      if (depthA != depthB) return depthA.compareTo(depthB);
      return a.compareTo(b);
    });
  if (jsonPaths.isEmpty) {
    return _synthesizeCompanionPackage(files, fallbackName: fallbackName);
  }

  CompanionMetadata? metadata;
  Uint8List? manifestBytes;
  CompanionImportException? firstError;
  for (final String path in jsonPaths) {
    final Uint8List data = files[path]!;
    if (data.isEmpty) {
      firstError ??= const CompanionImportException(
        'Companion JSON is empty.',
      );
      continue;
    }
    final CompanionMetadata parsed;
    try {
      parsed = parseCompanionMetadata(data);
    } on CompanionImportException catch (error) {
      firstError ??= error;
      continue;
    }
    if (metadata != null) {
      throw const CompanionImportException(
        'Companion ZIP contains more than one companion JSON file.',
      );
    }
    metadata = parsed;
    manifestBytes = data;
  }
  if (metadata == null || manifestBytes == null) {
    throw firstError ??
        const CompanionImportException(
          'Companion ZIP is missing its JSON metadata file.',
        );
  }

  final Map<String, String> lowerPaths = <String, String>{
    for (final String path in files.keys) path.toLowerCase(): path,
  };
  final Map<String, String> baseNames = <String, String>{};
  for (final String path in files.keys) {
    final String base = path.split('/').last.toLowerCase();
    baseNames.putIfAbsent(base, () => path);
  }
  String? findFile(String candidate) {
    if (files.containsKey(candidate)) return candidate;
    final String? lower = lowerPaths[candidate.toLowerCase()];
    if (lower != null) return lower;
    return baseNames[candidate.split('/').last.toLowerCase()];
  }

  final Map<int, Uint8List> frames = <int, Uint8List>{};
  for (final int frame in metadata.usedFrames) {
    final String fileName = companionFrameFileName(frame);
    final List<String> candidates = <String>[
      if (metadata.art.isNotEmpty) '${metadata.art}/$fileName',
      '${metadata.id}_frames/$fileName',
      'frames/$fileName',
      fileName,
    ];
    String? found;
    for (final String candidate in candidates) {
      final String? match = findFile(candidate);
      if (match != null) {
        found = match;
        break;
      }
    }
    if (found == null) {
      throw CompanionImportException(
        'Companion ZIP is missing frame $frame ($fileName).',
      );
    }
    final Uint8List frameBytes = files[found]!;
    if (!isCompanionPng(frameBytes)) {
      throw CompanionImportException(
        'Companion frame $frame ($fileName) is not a valid PNG image.',
      );
    }
    frames[frame] = frameBytes;
  }

  return CompanionPackage(
    metadata: metadata,
    jsonBytes: manifestBytes,
    frames: Map<int, Uint8List>.unmodifiable(frames),
  );
}

/// Builds a runnable companion from a pack that has PNG frames but no JSON
/// manifest (or a manifest that only describes part of the pack).
CompanionPackage _synthesizeCompanionPackage(
  Map<String, Uint8List> files, {
  String? fallbackName,
}) {
  final List<String> pngPaths = files.keys
      .where((String path) => path.toLowerCase().endsWith('.png'))
      .toList()
    ..sort((String a, String b) {
      final int depthA = '/'.allMatches(a).length;
      final int depthB = '/'.allMatches(b).length;
      if (depthA != depthB) return depthA.compareTo(depthB);
      return a.compareTo(b);
    });
  final Map<int, Uint8List> frames = <int, Uint8List>{};
  final Map<int, String> frameSources = <int, String>{};
  for (final String path in pngPaths) {
    final Uint8List data = files[path]!;
    if (!isCompanionPng(data)) continue;
    final String base = path.split('/').last;
    final RegExpMatch? match = RegExp(
      r'^(?:frame[\s_-]*)?(\d+)\.png$',
      caseSensitive: false,
    ).firstMatch(base);
    int? number = match == null ? null : int.tryParse(match.group(1)!);
    if (number == null ||
        number < 1 ||
        number > _kMaxFrame ||
        frames.containsKey(number)) {
      number = null;
      for (int candidate = 1; candidate <= _kMaxFrame; candidate++) {
        if (!frames.containsKey(candidate)) {
          number = candidate;
          break;
        }
      }
    }
    if (number == null) continue;
    frames[number] = data;
    frameSources[number] = path;
  }
  if (frames.isEmpty) {
    throw const CompanionImportException(
      'Companion ZIP is missing its JSON metadata file and has no PNG frames.',
    );
  }
  final List<int> numbers = frames.keys.toList()..sort();

  const Set<String> genericFolders = <String>{
    'frames',
    'frame',
    'images',
    'image',
    'png',
    'sprites',
    'sprite',
    'assets',
  };
  String? folderCandidate;
  for (final int frame in numbers) {
    final List<String> segments = frameSources[frame]!.split('/')
      ..removeLast();
    for (final String segment in segments) {
      if (segment.isEmpty || genericFolders.contains(segment.toLowerCase())) {
        continue;
      }
      folderCandidate = segment;
      break;
    }
    if (folderCandidate != null) break;
  }

  final String? providedName = fallbackName?.trim();
  final String sourceLabel = (providedName != null && providedName.isNotEmpty)
      ? providedName
      : (folderCandidate ?? 'imported');
  final String id = _sanitizeCompanionId(sourceLabel);
  String name = sourceLabel
      .replaceAll(RegExp(r'[_\-\s]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (name.isEmpty) {
    name = 'Imported Companion';
  }
  if (name.length > 80) {
    name = name.substring(0, 80).trim();
  }

  final Map<String, dynamic> rects = <String, dynamic>{};
  for (final int frame in numbers) {
    final int? width = _pngWidth(frames[frame]!);
    final int? height = _pngHeight(frames[frame]!);
    final double w = (width != null && width > 0) ? width.toDouble() : 96;
    final double h = (height != null && height > 0) ? height.toDouble() : 120;
    const double canvas = 144;
    final double scaledW = w * canvas / h;
    final double x = (canvas - scaledW) / 2;
    rects['$frame'] = <double>[
      double.parse(x.toStringAsFixed(2)),
      0.0,
      double.parse(scaledW.toStringAsFixed(2)),
      canvas,
    ];
  }

  final Map<String, dynamic> manifest = <String, dynamic>{
    'id': id,
    'name': name,
    'source': 'Imported',
    'tagline': 'Imported companion pack',
    'accent': '#37C5CC',
    'order': 100,
    'render': 'sprite',
    'canvas_h': 144,
    'preview_frame': numbers.first,
    'frame_anim': <String, dynamic>{
      'canvas': 144,
      'rects': rects,
      'clips': <String, dynamic>{
        'idle': <String, dynamic>{
          'frames': numbers,
          'fps': 8,
          'hold': false,
        },
      },
    },
  };
  final Uint8List manifestBytes = Uint8List.fromList(
    utf8.encode(jsonEncode(manifest)),
  );
  final CompanionMetadata metadata = parseCompanionMetadata(manifestBytes);
  return CompanionPackage(
    metadata: metadata,
    jsonBytes: manifestBytes,
    frames: Map<int, Uint8List>.unmodifiable(frames),
  );
}

String _sanitizeCompanionId(String raw) {
  String value = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]+'), '-');
  value = value.replaceAll(RegExp(r'^[^a-z0-9]+'), '');
  value = value.replaceAll(RegExp(r'[-_]+$'), '');
  if (value.length > 64) {
    value = value.substring(0, 64).replaceAll(RegExp(r'[-_]+$'), '');
  }
  if (value.isEmpty) value = 'imported';
  for (final CompanionSeed builtIn in kCompanions) {
    if (builtIn.id == value) {
      final String prefix =
          value.length > 56 ? value.substring(0, 56) : value;
      return '$prefix-custom';
    }
  }
  return value;
}

int? _pngWidth(Uint8List bytes) {
  if (bytes.length < 24) return null;
  final int value = (bytes[16] << 24) |
      (bytes[17] << 16) |
      (bytes[18] << 8) |
      bytes[19];
  return value > 0 ? value : null;
}

int? _pngHeight(Uint8List bytes) {
  if (bytes.length < 24) return null;
  final int value = (bytes[20] << 24) |
      (bytes[21] << 16) |
      (bytes[22] << 8) |
      bytes[23];
  return value > 0 ? value : null;
}

/// Loads one validated imported companion from `<root>/<id>/<id>.json` and
/// `<root>/<id>/frames/frameNN.png`. Returns null when the folder is invalid.
CompanionSeed? readStoredCompanion(Directory directory, String id) {
  try {
    if (!_kCompanionIdPattern.hasMatch(id)) return null;
    final String separator = Platform.pathSeparator;
    final File manifest = File('${directory.path}$separator$id.json');
    if (!manifest.existsSync()) return null;
    final CompanionMetadata metadata =
        parseCompanionMetadata(manifest.readAsBytesSync());
    if (metadata.id != id) return null;
    for (final int frame in metadata.usedFrames) {
      final File file = File(
        '${directory.path}${separator}frames'
        '$separator${companionFrameFileName(frame)}',
      );
      if (!file.existsSync()) return null;
      final Uint8List bytes = file.readAsBytesSync();
      if (!isCompanionPng(bytes)) return null;
    }
    return metadata.toSeed(importedDirectory: directory.path);
  } catch (_) {
    return null;
  }
}
