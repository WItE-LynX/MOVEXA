import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart'
    show AESEngine, CBCBlockCipher, KeyParameter, ParametersWithIV;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/content/content_type.dart';

enum DownloadStatus { queued, downloading, completed, failed, cancelled }

/// One real download started from an extension link.
class DownloadTask {
  DownloadTask({
    required this.id,
    required this.name,
    required this.url,
    required this.provider,
    this.quality,
    this.headers = const <String, String>{},
    this.isHls = false,
    this.status = DownloadStatus.queued,
    this.receivedBytes = 0,
    this.totalBytes,
    this.filePath,
    this.error,
    this.contentType = ContentType.movieTv,
    this.titleName = '',
    this.episodeLabel = '',
    this.posterUrl,
    this.language,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String name;
  final String url;
  final String provider;
  final String? quality;
  final Map<String, String> headers;
  final bool isHls;
  final ContentType contentType;
  final String titleName;
  final String episodeLabel;
  final String? posterUrl;
  final String? language;
  final DateTime createdAt;

  DownloadStatus status;
  int receivedBytes;
  int? totalBytes;
  String? filePath;
  String? error;
  bool cancelRequested = false;

  double get progress {
    if (status == DownloadStatus.completed) return 1;
    final int? total = totalBytes;
    if (total == null || total <= 0) return 0;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }

  /// Groups episodes under the title they were downloaded from. Older saved
  /// tasks only have [name]; the fallback keeps them in a sensible folder.
  String get titleKey {
    if (titleName.trim().isNotEmpty) return titleName.trim();
    final int cut = name.indexOf(' · ');
    return cut <= 0 ? name : name.substring(0, cut).trim();
  }

  /// The episode/chapter line inside a title folder.
  String get episodeKey {
    if (episodeLabel.trim().isNotEmpty) return episodeLabel.trim();
    final int cut = name.indexOf(' · ');
    if (cut < 0 || cut + 3 >= name.length) return name;
    return name.substring(cut + 3).trim();
  }

  String get sizeLabel {
    final int? total = totalBytes;
    if (total == null || total <= 0) {
      if (receivedBytes <= 0) return '—';
      return _bytes(receivedBytes);
    }
    return _bytes(total);
  }

  String get statusLabel {
    switch (status) {
      case DownloadStatus.queued:
        return 'Queued';
      case DownloadStatus.downloading:
        if (isHls && totalBytes != null) {
          return 'Downloading · $receivedBytes/$totalBytes segments';
        }
        return totalBytes == null
            ? 'Downloading · ${_bytes(receivedBytes)}'
            : 'Downloading · ${(progress * 100).round()}%';
      case DownloadStatus.completed:
        return 'Downloaded · ${_bytes(receivedBytes)}';
      case DownloadStatus.failed:
        return error ?? 'Download failed';
      case DownloadStatus.cancelled:
        return 'Cancelled';
    }
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'url': url,
      'provider': provider,
      'quality': quality,
      'headers': headers,
      'isHls': isHls,
      'contentType': contentType.name,
      'titleName': titleName,
      'episodeLabel': episodeLabel,
      'posterUrl': posterUrl,
      'language': language,
      'status': status.name,
      'receivedBytes': receivedBytes,
      'totalBytes': totalBytes,
      'filePath': filePath,
      'error': error,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static DownloadTask? fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? url = json['url'];
    if (id is! String || name is! String || url is! String) return null;
    final Object? rawHeaders = json['headers'];
    final Object? rawStatus = json['status'];
    final Object? rawDate = json['createdAt'];
    return DownloadTask(
      id: id,
      name: name,
      url: url,
      provider: '${json['provider'] ?? ''}',
      quality: json['quality'] as String?,
      headers: rawHeaders is Map
          ? rawHeaders.map(
              (Object? key, Object? value) => MapEntry('$key', '$value'),
            )
          : const <String, String>{},
      isHls: json['isHls'] == true,
      contentType: ContentTypeInfo.fromStorage(json['contentType'] as String?),
      titleName: '${json['titleName'] ?? ''}',
      episodeLabel: '${json['episodeLabel'] ?? ''}',
      posterUrl: json['posterUrl'] as String?,
      language: json['language'] as String?,
      status: DownloadStatus.values.firstWhere(
        (DownloadStatus value) => value.name == rawStatus,
        orElse: () => DownloadStatus.cancelled,
      ),
      receivedBytes: _int(json['receivedBytes']),
      totalBytes: json['totalBytes'] == null ? null : _int(json['totalBytes']),
      filePath: json['filePath'] as String?,
      error: json['error'] as String?,
      createdAt: rawDate is String
          ? DateTime.tryParse(rawDate) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  static int _int(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static String _bytes(int value) {
    if (value >= 1024 * 1024 * 1024) {
      return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (value >= 1024 * 1024) {
      return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (value >= 1024) return '${(value / 1024).toStringAsFixed(0)} KB';
    return '$value B';
  }

  /// Public size formatter used by the grouped Downloads screen.
  static String bytes(int value) => _bytes(value);
}

/// Real HTTP downloader used by the source browser and Downloads screen.
///
/// Direct files stream to a `.part` file. HLS playlists are resolved to the
/// media playlist closest to the requested quality, then downloaded segment by
/// segment. AES-128-CBC segments are decrypted (key rotation included), fMP4
/// init segments are preserved, and the output is written as `.mp4` for fMP4
/// playlists or `.ts` for MPEG-TS ones.
class DownloadService extends ChangeNotifier {
  DownloadService._();

  static final DownloadService instance = DownloadService._();
  static const String _prefsKey = 'downloads.tasks.v1';
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

  final List<DownloadTask> _tasks = <DownloadTask>[];
  bool _loaded = false;

  List<DownloadTask> get tasks => List<DownloadTask>.unmodifiable(_tasks);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final Object? item in decoded) {
        if (item is! Map) continue;
        final DownloadTask? task = DownloadTask.fromJson(
          item.map((Object? key, Object? value) => MapEntry('$key', value)),
        );
        if (task != null) _tasks.add(task);
      }
      notifyListeners();
    } catch (_) {
      // No preferences plugin (tests) or a corrupt list: start empty.
    }
  }

  Future<DownloadTask> start({
    required String url,
    required String name,
    required String provider,
    String? quality,
    Map<String, String> headers = const <String, String>{},
    bool isHls = false,
    ContentType contentType = ContentType.movieTv,
    String? titleName,
    String? episodeLabel,
    String? posterUrl,
    String? language,
  }) async {
    await load();
    final DownloadTask task = DownloadTask(
      id: 'dl-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      url: url,
      provider: provider,
      quality: quality,
      headers: headers,
      isHls: isHls || url.split('?').first.toLowerCase().endsWith('.m3u8'),
      contentType: contentType,
      titleName: titleName ?? '',
      episodeLabel: episodeLabel ?? '',
      posterUrl: posterUrl,
      language: language,
      createdAt: DateTime.now(),
    );
    _tasks.insert(0, task);
    notifyListeners();
    unawaited(_run(task));
    return task;
  }

  void cancel(DownloadTask task) {
    if (task.status == DownloadStatus.completed) return;
    task.cancelRequested = true;
    task.status = DownloadStatus.cancelled;
    notifyListeners();
    unawaited(_persist());
  }

  Future<void> remove(DownloadTask task) async {
    task.cancelRequested = true;
    _tasks.remove(task);
    final String? path = task.filePath;
    if (path != null) {
      final File file = File(path);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {
          // The file may be in use by the player; the task is still removed.
        }
      }
    }
    notifyListeners();
    await _persist();
  }

  Future<void> _run(DownloadTask task) async {
    task.status = DownloadStatus.downloading;
    notifyListeners();
    try {
      final Directory root = await getApplicationDocumentsDirectory();
      final Directory dir = Directory(
        '${root.path}${Platform.pathSeparator}downloads',
      );
      if (!await dir.exists()) await dir.create(recursive: true);
      final String safe = _safeName(task.name);
      final File target;
      if (task.isHls) {
        target = await _downloadHls(task, dir, safe);
      } else {
        target = File(
          '${dir.path}${Platform.pathSeparator}$safe${_extension(task.url)}',
        );
        task.filePath = target.path;
        await _downloadFile(task, target);
      }
      if (task.cancelRequested) {
        if (await target.exists()) await target.delete();
        return;
      }
      task.status = DownloadStatus.completed;
      task.receivedBytes = await target.length();
      task.totalBytes = task.receivedBytes;
      task.error = null;
    } catch (error) {
      if (!task.cancelRequested) {
        task.status = DownloadStatus.failed;
        task.error = _message(error);
      }
    }
    notifyListeners();
    await _persist();
  }

  Future<void> _downloadFile(DownloadTask task, File target) async {
    final HttpClient client = HttpClient();
    final File partial = File('${target.path}.part');
    try {
      final HttpClientRequest request =
          await client.getUrl(Uri.parse(task.url));
      _headers(task).forEach(request.headers.set);
      final HttpClientResponse response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      task.totalBytes =
          response.contentLength > 0 ? response.contentLength : null;
      final IOSink sink = partial.openWrite();
      try {
        await for (final List<int> chunk in response) {
          if (task.cancelRequested) break;
          sink.add(chunk);
          task.receivedBytes += chunk.length;
          notifyListeners();
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (task.cancelRequested) {
        if (await partial.exists()) await partial.delete();
        return;
      }
      if (await target.exists()) await target.delete();
      await partial.rename(target.path);
    } finally {
      client.close(force: true);
    }
  }

  Future<File> _downloadHls(
    DownloadTask task,
    Directory dir,
    String safe,
  ) async {
    final HttpClient client = HttpClient();
    try {
      final ({String url, String text}) resolved =
          await _resolveMediaPlaylist(client, task);
      final _HlsPlaylist playlist =
          _parseHlsMedia(resolved.text, Uri.parse(resolved.url));
      if (playlist.segments.isEmpty) {
        throw const HttpException('The HLS playlist has no segments.');
      }
      final bool fmp4 = playlist.segments
          .any((_HlsSegment segment) => segment.mapUrl != null);
      final File target = File(
        '${dir.path}${Platform.pathSeparator}$safe${fmp4 ? '.mp4' : '.ts'}',
      );
      task.filePath = target.path;
      final File partial = File('${target.path}.part');
      task.totalBytes = playlist.segments.length;
      task.receivedBytes = 0;

      final Map<String, Uint8List?> keys = <String, Uint8List?>{};
      final Set<String> writtenMaps = <String>{};
      final IOSink sink = partial.openWrite();
      try {
        for (int index = 0; index < playlist.segments.length; index++) {
          if (task.cancelRequested) break;
          final _HlsSegment segment = playlist.segments[index];
          final String? mapUrl = segment.mapUrl;
          if (mapUrl != null && writtenMaps.add(mapUrl)) {
            final Uint8List? init = await _fetchBytes(client, mapUrl, task);
            if (init == null) {
              throw const HttpException(
                'The HLS init segment could not be downloaded.',
              );
            }
            sink.add(init);
          }
          Uint8List? data = await _fetchBytes(client, segment.url, task);
          if (data == null) {
            if (task.cancelRequested) break;
            throw HttpException(
              'Segment ${index + 1} of ${playlist.segments.length} '
              'could not be downloaded.',
            );
          }
          final _HlsKey? key = segment.key;
          if (key != null) {
            Uint8List? keyBytes = keys[key.url];
            if (!keys.containsKey(key.url)) {
              keyBytes = await _fetchBytes(client, key.url, task);
              keys[key.url] = keyBytes;
            }
            if (keyBytes == null || keyBytes.length != 16) {
              throw const HttpException(
                'The HLS decryption key could not be downloaded.',
              );
            }
            final Uint8List iv = key.iv ?? hlsSeqIv(segment.sequence);
            data = await compute(
              _hlsDecryptSegment,
              <Uint8List>[data, keyBytes, iv],
            );
          }
          if (!fmp4) data = hlsStripToTsSync(data);
          sink.add(data);
          task.receivedBytes = index + 1;
          notifyListeners();
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (task.cancelRequested) {
        if (await partial.exists()) await partial.delete();
        throw const _DownloadCancelled();
      }
      if (await target.exists()) await target.delete();
      await partial.rename(target.path);
      return target;
    } finally {
      client.close(force: true);
    }
  }

  /// Follows master playlists down to a media playlist, choosing the variant
  /// closest to the requested quality (highest bandwidth when unknown).
  Future<({String url, String text})> _resolveMediaPlaylist(
    HttpClient client,
    DownloadTask task,
  ) async {
    Uri current = Uri.parse(task.url);
    for (int depth = 0; depth < 3; depth++) {
      final String text = await _get(client, current, task);
      final List<_HlsVariant> variants = _parseHlsVariants(text, current);
      if (variants.isEmpty) return (url: current.toString(), text: text);
      current = Uri.parse(_pickVariant(variants, task.quality).url);
    }
    throw const HttpException('The HLS master playlist nests too deeply.');
  }

  _HlsVariant _pickVariant(List<_HlsVariant> variants, String? quality) {
    // Variants arrive sorted highest-bandwidth first.
    final int? want = quality == null
        ? null
        : int.tryParse(
            RegExp(r'(\d{3,4})').firstMatch(quality)?.group(1) ?? '',
          );
    final List<_HlsVariant> sized = variants
        .where((_HlsVariant variant) => variant.height != null)
        .toList(growable: false);
    if (want == null || sized.isEmpty) return variants.first;
    _HlsVariant best = sized.first;
    int bestDelta = 1 << 30;
    for (final _HlsVariant variant in sized) {
      final int delta = (variant.height! - want).abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        best = variant;
      }
    }
    return best;
  }

  Future<String> _get(
    HttpClient client,
    Uri uri,
    DownloadTask task,
  ) async {
    final HttpClientRequest request = await client.getUrl(uri);
    _headers(task).forEach(request.headers.set);
    final HttpClientResponse response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    return response.transform(utf8.decoder).join();
  }

  /// Fetches a segment (or key) with a few retries. 4xx answers are not
  /// retried: the resource is gone or forbidden and retrying only delays the
  /// failure.
  Future<Uint8List?> _fetchBytes(
    HttpClient client,
    String url,
    DownloadTask task,
  ) async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      if (task.cancelRequested) return null;
      try {
        final HttpClientRequest request = await client.getUrl(Uri.parse(url));
        _headers(task).forEach(request.headers.set);
        final HttpClientResponse response = await request.close();
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final BytesBuilder builder = BytesBuilder(copy: false);
          await response.forEach(builder.add);
          return builder.takeBytes();
        }
        await response.drain<void>();
        if (response.statusCode >= 400 && response.statusCode < 500) {
          return null;
        }
      } catch (_) {
        // Timeout, reset, DNS: exactly what a retry is for.
      }
      if (attempt < 3) {
        await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
      }
    }
    return null;
  }

  Map<String, String> _headers(DownloadTask task) {
    return <String, String>{
      'User-Agent': _userAgent,
      'Accept': '*/*',
      ...task.headers,
    };
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final DownloadTask task in _tasks)
          if (task.status == DownloadStatus.completed ||
              task.status == DownloadStatus.failed)
            task.toJson(),
      ];
      await prefs.setString(_prefsKey, jsonEncode(payload));
    } catch (_) {
      // Persistence is best-effort; the active task list keeps working.
    }
  }

  static String _safeName(String name) {
    final String cleaned = name
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? 'video' : cleaned;
  }

  static String _extension(String url) {
    final String path = Uri.tryParse(url)?.path ?? '';
    final String ext = path.contains('.') ? path.split('.').last : '';
    if (ext.length >= 2 && ext.length <= 4) return '.$ext';
    return '.mp4';
  }

  static String _message(Object error) {
    if (error is HttpException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }
}

// -- HLS parsing and decryption ----------------------------------------------

class _HlsVariant {
  const _HlsVariant({required this.url, this.bandwidth, this.height});

  final String url;
  final int? bandwidth;
  final int? height;
}

class _HlsKey {
  const _HlsKey({required this.url, this.iv});

  final String url;
  final Uint8List? iv;
}

class _HlsSegment {
  const _HlsSegment({
    required this.url,
    required this.sequence,
    this.key,
    this.mapUrl,
  });

  final String url;

  /// Media sequence number used for the default IV when no `IV=` is present.
  final int sequence;
  final _HlsKey? key;
  final String? mapUrl;
}

class _HlsPlaylist {
  int mediaSequence = 0;
  final List<_HlsSegment> segments = <_HlsSegment>[];
}

class _DownloadCancelled implements Exception {
  const _DownloadCancelled();
}

/// Parses a master playlist's variants, highest bandwidth first.
List<_HlsVariant> _parseHlsVariants(String text, Uri base) {
  final List<_HlsVariant> variants = <_HlsVariant>[];
  int? bandwidth;
  int? height;
  bool pending = false;
  for (final String raw in const LineSplitter().convert(text)) {
    final String line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#EXT-X-STREAM-INF:')) {
      final String attrs = line.substring('#EXT-X-STREAM-INF:'.length);
      bandwidth = int.tryParse(
        RegExp(r'BANDWIDTH=(\d+)').firstMatch(attrs)?.group(1) ?? '',
      );
      height = int.tryParse(
        RegExp(r'RESOLUTION=\d+x(\d+)').firstMatch(attrs)?.group(1) ?? '',
      );
      pending = true;
      continue;
    }
    if (line.startsWith('#')) continue;
    if (pending) {
      variants.add(
        _HlsVariant(
          url: base.resolve(line).toString(),
          bandwidth: bandwidth,
          height: height,
        ),
      );
      pending = false;
      bandwidth = null;
      height = null;
    }
  }
  variants.sort((_HlsVariant a, _HlsVariant b) {
    final int byBandwidth = (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0);
    if (byBandwidth != 0) return byBandwidth;
    return (b.height ?? 0).compareTo(a.height ?? 0);
  });
  return variants;
}

/// Parses a media playlist, keeping the key and init segment active at each
/// segment so rotated keys and fMP4 headers are handled.
_HlsPlaylist _parseHlsMedia(String text, Uri base) {
  final _HlsPlaylist playlist = _HlsPlaylist();
  _HlsKey? key;
  String? mapUrl;
  for (final String raw in const LineSplitter().convert(text)) {
    final String line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#EXT-X-MEDIA-SEQUENCE:')) {
      playlist.mediaSequence = int.tryParse(
            line.substring('#EXT-X-MEDIA-SEQUENCE:'.length).trim(),
          ) ??
          0;
    } else if (line.startsWith('#EXT-X-KEY:')) {
      final String attrs = line.substring('#EXT-X-KEY:'.length);
      final String method =
          (RegExp(r'METHOD=([^,]+)').firstMatch(attrs)?.group(1) ?? 'NONE')
              .trim()
              .toUpperCase();
      if (method == 'NONE') {
        key = null;
      } else if (method == 'AES-128') {
        final String? uri =
            RegExp(r'URI="([^"]+)"').firstMatch(attrs)?.group(1);
        if (uri != null) {
          final String? rawIv =
              RegExp(r'IV=([^,]+)').firstMatch(attrs)?.group(1);
          key = _HlsKey(
            url: base.resolve(uri).toString(),
            iv: rawIv == null ? null : hlsParseHexIv(rawIv),
          );
        }
      } else {
        throw HttpException(
          'This HLS stream uses $method encryption, which cannot be saved yet.',
        );
      }
    } else if (line.startsWith('#EXT-X-MAP:')) {
      final String? uri = RegExp(r'URI="([^"]+)"').firstMatch(line)?.group(1);
      if (uri != null) mapUrl = base.resolve(uri).toString();
    } else if (!line.startsWith('#')) {
      playlist.segments.add(
        _HlsSegment(
          url: base.resolve(line).toString(),
          sequence: playlist.mediaSequence + playlist.segments.length,
          key: key,
          mapUrl: mapUrl,
        ),
      );
    }
  }
  return playlist;
}

/// AES-128-CBC decrypt with PKCS7 unpadding. Non-block-aligned input is
/// returned unchanged (it was never encrypted).
Uint8List hlsAesCbcDecrypt(Uint8List data, Uint8List key, Uint8List iv) {
  if (data.isEmpty || data.length % 16 != 0) return data;
  final CBCBlockCipher cipher = CBCBlockCipher(AESEngine())
    ..init(false, ParametersWithIV<KeyParameter>(KeyParameter(key), iv));
  final Uint8List out = Uint8List(data.length);
  for (int offset = 0; offset < data.length; offset += 16) {
    cipher.processBlock(data, offset, out, offset);
  }
  final int pad = out[out.length - 1];
  if (pad >= 1 && pad <= 16 && pad <= out.length) {
    bool valid = true;
    for (int index = out.length - pad; index < out.length; index++) {
      if (out[index] != pad) {
        valid = false;
        break;
      }
    }
    if (valid) return Uint8List.sublistView(out, 0, out.length - pad);
  }
  return out;
}

/// Default HLS IV: the segment's media sequence number as 16 big-endian bytes.
Uint8List hlsSeqIv(int sequence) {
  final Uint8List iv = Uint8List(16);
  int value = sequence;
  for (int index = 15; index >= 0 && value != 0; index--) {
    iv[index] = value & 0xff;
    value >>= 8;
  }
  return iv;
}

/// Parses `IV=0x…` (32 hex digits, optional 0x) into 16 bytes.
Uint8List? hlsParseHexIv(String value) {
  String hex = value.trim();
  if (hex.startsWith('0x') || hex.startsWith('0X')) {
    hex = hex.substring(2);
  }
  if (hex.length != 32) return null;
  final Uint8List out = Uint8List(16);
  for (int index = 0; index < 16; index++) {
    final int? byte = int.tryParse(
      hex.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
    if (byte == null) return null;
    out[index] = byte;
  }
  return out;
}

/// Strips a decoy prefix (e.g. a tiny image) before MPEG-TS packet data by
/// finding three consecutive 188-byte packets that start with 0x47. A clean
/// segment is returned unchanged.
Uint8List hlsStripToTsSync(Uint8List segment) {
  const int packet = 188;
  if (segment.length < packet * 3) return segment;
  final int limit = math.min(segment.length - packet * 2, 4096);
  for (int offset = 0; offset < limit; offset++) {
    if (segment[offset] == 0x47 &&
        segment[offset + packet] == 0x47 &&
        segment[offset + packet * 2] == 0x47) {
      return offset == 0 ? segment : Uint8List.sublistView(segment, offset);
    }
  }
  return segment;
}

/// [hlsAesCbcDecrypt] shaped for [compute]: one list argument so it can cross
/// an isolate boundary.
Uint8List _hlsDecryptSegment(List<Uint8List> payload) =>
    hlsAesCbcDecrypt(payload[0], payload[1], payload[2]);
