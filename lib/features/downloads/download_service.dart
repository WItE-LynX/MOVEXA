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
import '../player/playback_source.dart';
import '../player/subtitle_ingest.dart';
import 'dash_download.dart';
import 'download_background.dart';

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
    this.isDash = false,
    this.isDashDownload = false,
    this.status = DownloadStatus.queued,
    this.receivedBytes = 0,
    this.downloadedBytes = 0,
    this.startedAt,
    this.totalBytes,
    this.filePath,
    this.error,
    this.contentType = ContentType.movieTv,
    this.titleName = '',
    this.episodeLabel = '',
    this.posterUrl,
    this.episodePosterUrl,
    this.language,
    this.subtitles = const <PlaybackSubtitle>[],
    this.episodeNumber,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  String name;
  String url;
  String provider;
  String? quality;
  Map<String, String> headers;
  bool isHls;
  bool isDash;
  ContentType contentType;
  String titleName;
  String episodeLabel;
  String? posterUrl;

  /// The source's own episode thumbnail, when it supplied one. The folder still
  /// uses [posterUrl]; the episode row uses this first.
  String? episodePosterUrl;
  String? language;

  /// Provider caption tracks captured with the stream. They are copied into
  /// the subtitle store when the download starts, so the offline copy lists
  /// and applies them exactly like streaming playback does.
  List<PlaybackSubtitle> subtitles;
  int? episodeNumber;
  final DateTime createdAt;

  DownloadStatus status;
  int receivedBytes;

  /// Real bytes written so far. HLS/DASH count segments in [receivedBytes], so
  /// this is what the UI shows in MB while those downloads run.
  int downloadedBytes;
  DateTime? startedAt;
  int? totalBytes;
  String? filePath;
  String? error;
  bool cancelRequested = false;

  /// Completed DASH downloads keep a rewritten manifest plus segment files in
  /// the manifest's folder. [filePath] points at the manifest.
  bool isDashDownload;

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

  /// The episode identity used to keep one row per download. Two links for the
  /// same title/episode (even from different sources) must replace each other
  /// instead of stacking up duplicate rows.
  String get downloadKey => '${contentType.name}|$titleKey|$episodeKey';

  String get sizeLabel {
    // HLS and DASH count segments while downloading; show the real bytes
    // received instead so the row reads "52.3 MB", never a fake "581 B".
    if ((isHls || isDash) && status == DownloadStatus.downloading) {
      return downloadedBytes > 0 ? _bytes(downloadedBytes) : '—';
    }
    // An interrupted DASH folder is kept on disk so Retry can resume it. Show
    // how much is already saved instead of hiding the partial file size.
    if ((isHls || isDash) && status == DownloadStatus.failed) {
      return downloadedBytes > 0 ? _bytes(downloadedBytes) : '—';
    }
    // A cancelled or restarted stream has had its partial output deleted.
    if ((isHls || isDash) && status != DownloadStatus.completed) return '—';
    final int? total = totalBytes;
    if (total == null || total <= 0) {
      if (receivedBytes <= 0) return '—';
      return _bytes(receivedBytes);
    }
    return _bytes(total);
  }

  /// Time left based on the speed so far. Segment counts and byte counts both
  /// work because the ratio uses whatever unit [receivedBytes] holds.
  Duration? get remainingTime {
    if (status != DownloadStatus.downloading) return null;
    final int? total = totalBytes;
    if (total == null || total <= 0 || receivedBytes <= 0) return null;
    final DateTime start = startedAt ?? createdAt;
    final int elapsed = DateTime.now().difference(start).inMilliseconds;
    if (elapsed < 2000) return null;
    final int remaining =
        ((total - receivedBytes) * (elapsed / receivedBytes)).round();
    return Duration(milliseconds: math.max(0, remaining));
  }

  String get _timeLeftLabel {
    final Duration? left = remainingTime;
    if (left == null) return '';
    if (left.inSeconds < 45) return 'less than a minute left';
    if (left.inMinutes < 60) return '~${left.inMinutes} min left';
    final int hours = left.inHours;
    final int minutes = left.inMinutes.remainder(60);
    return minutes == 0 ? '~$hours h left' : '~$hours h $minutes min left';
  }

  String get statusLabel {
    switch (status) {
      case DownloadStatus.queued:
        return 'Queued';
      case DownloadStatus.downloading:
        if (isHls || isDash) {
          final int total = totalBytes ?? 0;
          final int received =
              downloadedBytes > 0 ? downloadedBytes : receivedBytes;
          if (received <= 0) return 'Downloading';
          final String size = total > 0
              ? '${_bytes(received)} of ${_bytes(total)}'
              : '${_bytes(received)} downloaded';
          final String percent =
              total > 0 ? ' · ${(progress * 100).round()}%' : '';
          final String left = _timeLeftLabel;
          return left.isEmpty
              ? 'Downloading · $size$percent'
              : 'Downloading · $size$percent · $left';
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
      'isDash': isDash,
      'isDashDownload': isDashDownload,
      'contentType': contentType.name,
      'titleName': titleName,
      'episodeLabel': episodeLabel,
      'posterUrl': posterUrl,
      'episodePosterUrl': episodePosterUrl,
      'language': language,
      'subtitles': <Object?>[
        for (final PlaybackSubtitle subtitle in subtitles) subtitle.toJson(),
      ],
      'episodeNumber': episodeNumber,
      'status': status.name,
      'receivedBytes': receivedBytes,
      'downloadedBytes': downloadedBytes,
      'startedAt': startedAt?.toIso8601String(),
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
      isDash: json['isDash'] == true,
      isDashDownload: json['isDashDownload'] == true,
      contentType: ContentTypeInfo.fromStorage(json['contentType'] as String?),
      titleName: '${json['titleName'] ?? ''}',
      episodeLabel: '${json['episodeLabel'] ?? ''}',
      posterUrl: json['posterUrl'] as String?,
      episodePosterUrl: json['episodePosterUrl'] as String?,
      language: json['language'] as String?,
      subtitles: json['subtitles'] is List
          ? <PlaybackSubtitle>[
              for (final Object? raw in json['subtitles']! as List)
                if (PlaybackSubtitle.fromJson(raw)
                    case final PlaybackSubtitle subtitle)
                  subtitle,
            ]
          : const <PlaybackSubtitle>[],
      episodeNumber: json['episodeNumber'] is num
          ? (json['episodeNumber']! as num).toInt()
          : int.tryParse('${json['episodeNumber']}'),
      status: DownloadStatus.values.firstWhere(
        (DownloadStatus value) => value.name == rawStatus,
        orElse: () => DownloadStatus.cancelled,
      ),
      receivedBytes: _int(json['receivedBytes']),
      downloadedBytes: _int(json['downloadedBytes']),
      startedAt: json['startedAt'] is String
          ? DateTime.tryParse(json['startedAt'] as String)
          : null,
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

/// A task left queued/downloading by a previous app process cannot resume.
/// Marks it failed so the download stays visible and can be retried instead of
/// silently disappearing from the list.
bool markInterruptedDownloads(List<DownloadTask> tasks) {
  bool changed = false;
  for (final DownloadTask task in tasks) {
    if (task.status == DownloadStatus.queued ||
        task.status == DownloadStatus.downloading) {
      task.status = DownloadStatus.failed;
      task.error = 'Download was interrupted. Start it again.';
      changed = true;
    }
  }
  return changed;
}

/// Removes entries produced by the old bug that saved only a `.mpd` manifest
/// as the episode. They are a few kilobytes, never play, and must not appear
/// next to the real download. The orphan file is deleted as well.
Future<bool> removeLegacyManifestTasks(List<DownloadTask> tasks) async {
  final List<DownloadTask> legacy = <DownloadTask>[
    for (final DownloadTask task in tasks)
      if (!task.isDashDownload &&
          (task.filePath ?? '').toLowerCase().endsWith('.mpd') &&
          (task.status == DownloadStatus.completed ||
              (task.status == DownloadStatus.failed &&
                  (task.error ?? '').contains('Only the DASH playlist'))))
        task,
  ];
  for (final DownloadTask task in legacy) {
    tasks.remove(task);
    final String? path = task.filePath;
    if (path == null) continue;
    try {
      final File file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // The file may already be gone; removing the task is what matters.
    }
  }
  return legacy.isNotEmpty;
}

/// Deletes half-written output that no saved task points at any more: DASH
/// folders that are not in [keep], and stale `.part` files from direct
/// downloads. Runs on startup so a killed process cannot leak storage.
Future<void> removeOrphanDownloadOutputs(
  Directory root,
  Set<String> keep,
) async {
  if (!await root.exists()) return;
  final List<FileSystemEntity> entries = await root.list().toList();
  for (final FileSystemEntity entity in entries) {
    if (entity is Directory) {
      if (keep.contains(entity.path)) continue;
      try {
        await entity.delete(recursive: true);
      } catch (_) {
        // A file inside may still be open; try again next launch.
      }
    } else if (entity is File &&
        (entity.path.endsWith('.part') || entity.path.endsWith('.mpd'))) {
      try {
        await entity.delete();
      } catch (_) {
        // Best-effort cleanup; the next launch retries.
      }
    }
  }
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

  /// A single download gets the whole segment budget; batch downloads split it
  /// so the app does not open dozens of sockets at once and stall the CDN.
  static const int _maxActiveDownloads = 3;
  static const int _maxDashWorkers = 16;
  static const int _maxHlsWorkers = 8;

  final List<DownloadTask> _tasks = <DownloadTask>[];
  bool _loaded = false;
  int _running = 0;
  bool _backgroundActive = false;
  bool _backgroundHold = false;
  String _backgroundText = '';
  int _backgroundAttempt = 0;
  Timer? _backgroundRetry;
  DateTime? _lastBackgroundTick;
  int _lastBackgroundPercent = -1;
  String _lastBackgroundDetail = '';

  List<DownloadTask> get tasks => List<DownloadTask>.unmodifiable(_tasks);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      final Object? decoded =
          raw == null || raw.isEmpty ? null : jsonDecode(raw);
      bool changed = false;
      final List<DownloadTask> interrupted = <DownloadTask>[];
      if (decoded is List) {
        for (final Object? item in decoded) {
          if (item is! Map) continue;
          final DownloadTask? task = DownloadTask.fromJson(
            item.map((Object? key, Object? value) => MapEntry('$key', value)),
          );
          if (task != null) _tasks.add(task);
        }
        for (final DownloadTask task in _tasks) {
          if (task.status == DownloadStatus.queued ||
              task.status == DownloadStatus.downloading) {
            interrupted.add(task);
          }
        }
        // Older builds saved a DASH manifest as if it were the episode. Those
        // entries are a few kilobytes and cannot play, so remove them entirely
        // instead of leaving a bogus second row for the same episode.
        changed = await removeLegacyManifestTasks(_tasks);
        changed = markInterruptedDownloads(_tasks) || changed;
      }
      await _removeOrphanOutputs();
      // A DASH download killed with the process has a folder full of segments.
      // Put it back in the queue so the user does not come back to a dead row;
      // `_downloadDash` skips every file that is already on disk.
      bool resumed = false;
      for (final DownloadTask task in interrupted) {
        final String? path = task.filePath;
        if (!task.isDashDownload || path == null || task.cancelRequested) {
          continue;
        }
        if (!await File(path).exists()) continue;
        task
          ..status = DownloadStatus.queued
          ..error = null
          ..startedAt = null;
        resumed = true;
        changed = true;
      }
      if (changed) await _persist();
      notifyListeners();
      _syncBackground();
      if (resumed) _schedule();
    } catch (_) {
      // No preferences plugin (tests) or a corrupt list: start empty.
    }
  }

  /// Starts the next queued episodes while keeping at most
  /// [_maxActiveDownloads] running. Each running task then splits the segment
  /// budget with its peers, so a batch saturates the connection without
  /// opening an unbounded number of sockets.
  void _schedule() {
    while (_running < _maxActiveDownloads) {
      DownloadTask? next;
      for (final DownloadTask task in _tasks.reversed) {
        if (task.status == DownloadStatus.queued && !task.cancelRequested) {
          next = task;
          break;
        }
      }
      if (next == null) break;
      _running++;
      unawaited(
        _run(next).whenComplete(() {
          _running = math.max(0, _running - 1);
          _schedule();
        }),
      );
    }
    _syncBackground();
  }

  /// Tells the Android host whether a foreground download service is needed.
  /// Only status changes call this, never the per-chunk progress path.
  void _syncBackground() {
    final List<DownloadTask> activeTasks = _tasks
        .where((DownloadTask task) =>
            task.status == DownloadStatus.downloading ||
            task.status == DownloadStatus.queued)
        .toList(growable: false);
    final int active = activeTasks.length;
    if (active <= 0 && !_backgroundHold) {
      _backgroundRetry?.cancel();
      _backgroundRetry = null;
      _backgroundAttempt++;
      _resetBackgroundProgress();
      if (!_backgroundActive) return;
      _backgroundActive = false;
      _backgroundText = '';
      unawaited(DownloadBackground.stop());
      return;
    }
    final String text;
    if (active <= 0) {
      text = 'Preparing downloads';
    } else if (active == 1) {
      final DownloadTask task = activeTasks.first;
      final String episode = task.episodeKey.trim();
      text = episode.isEmpty || episode == task.titleKey
          ? task.titleKey
          : '${task.titleKey} · $episode';
    } else {
      text = 'Downloading $active episodes';
    }
    if (_backgroundActive && text == _backgroundText) {
      _notifyBackgroundProgress();
      return;
    }
    _backgroundActive = true;
    _backgroundText = text;
    final int attempt = ++_backgroundAttempt;
    unawaited(
      DownloadBackground.start(text).then((bool started) {
        if (attempt != _backgroundAttempt || !_backgroundActive) return;
        if (!started) {
          // Android refused the start because the app was already backgrounded.
          // Retry shortly; promotion succeeds once the app is foreground again.
          _backgroundActive = false;
          _backgroundText = '';
          _scheduleBackgroundRetry();
          return;
        }
        // First progress frame: the sheet may have already resolved several
        // segments before the service was promoted.
        _notifyBackgroundProgress(force: true);
      }),
    );
  }

  /// Posts a determinate progress card with downloaded/total MB. Android
  /// notifications are expensive to rebuild, so updates are throttled to one
  /// per percent (or every few seconds when the size estimate is unknown).
  void _notifyBackgroundProgress({bool force = false}) {
    if (!_backgroundActive) return;
    final List<DownloadTask> active = <DownloadTask>[
      for (final DownloadTask task in _tasks)
        if (task.status == DownloadStatus.downloading) task,
    ];
    if (active.isEmpty) return;
    int downloaded = 0;
    int total = 0;
    bool hasTotal = true;
    for (final DownloadTask task in active) {
      // Direct files count bytes in receivedBytes; stream downloads mirror the
      // real bytes into downloadedBytes (receivedBytes carries the same value).
      downloaded +=
          task.downloadedBytes > 0 ? task.downloadedBytes : task.receivedBytes;
      final int? size = task.totalBytes;
      if (size == null || size <= 0) {
        hasTotal = false;
      } else {
        total += size;
      }
    }
    final int? percent = hasTotal && total > 0
        ? ((downloaded * 100) / total).round().clamp(0, 100)
        : null;
    final String detail = _backgroundProgressDetail(active, downloaded, total);
    final DateTime now = DateTime.now();
    final DateTime? last = _lastBackgroundTick;
    if (!force && last != null) {
      if (now.difference(last) < const Duration(milliseconds: 900)) return;
    }
    if (!force &&
        percent == _lastBackgroundPercent &&
        detail == _lastBackgroundDetail) {
      return;
    }
    _lastBackgroundTick = now;
    _lastBackgroundPercent = percent ?? -1;
    _lastBackgroundDetail = detail;
    unawaited(
      DownloadBackground.update(text: detail, percent: percent),
    );
  }

  String _backgroundProgressDetail(
    List<DownloadTask> active,
    int downloaded,
    int total,
  ) {
    final String size = total > 0
        ? '${DownloadTask.bytes(downloaded)} of ${DownloadTask.bytes(total)}'
        : '${DownloadTask.bytes(downloaded)} downloaded';
    final String remaining = total > downloaded
        ? ' · ${DownloadTask.bytes(total - downloaded)} left'
        : '';
    if (active.length == 1) {
      final DownloadTask task = active.single;
      final String episode = task.episodeKey.trim();
      final String name = episode.isEmpty || episode == task.titleKey
          ? task.titleKey
          : '${task.titleKey} · $episode';
      final String left = task._timeLeftLabel;
      return <String>[
        name,
        '$size$remaining',
        if (left.isNotEmpty) left,
      ].join(' · ');
    }
    return 'Downloading ${active.length} episodes · $size$remaining';
  }

  void _resetBackgroundProgress() {
    _lastBackgroundTick = null;
    _lastBackgroundPercent = -1;
    _lastBackgroundDetail = '';
  }

  void _scheduleBackgroundRetry() {
    if (_backgroundRetry != null) return;
    _backgroundRetry = Timer(const Duration(seconds: 20), () {
      _backgroundRetry = null;
      _syncBackground();
    });
  }

  /// Starts the foreground service before the download sheet resolves episode
  /// links. That resolution can outlive both the sheet and the foreground
  /// activity; holding the service here means a user who backgrounds the app
  /// immediately still gets uninterrupted downloads.
  void beginBackgroundHold() {
    _backgroundHold = true;
    _syncBackground();
  }

  void endBackgroundHold() {
    _backgroundHold = false;
    _syncBackground();
  }

  /// Segment workers for one task. A solo download gets the full budget; a
  /// batch divides it so three episodes do not each open sixteen sockets.
  int _workerCount(int available, int soloCap) {
    if (available <= 1) return available;
    final int active = _tasks
        .where((DownloadTask task) => task.status == DownloadStatus.downloading)
        .length;
    final int shared = active <= 1 ? soloCap : math.max(4, soloCap ~/ active);
    return math.max(1, math.min(shared, available));
  }

  HttpClient _newClient() {
    return HttpClient()
      ..connectionTimeout = const Duration(seconds: 20)
      ..idleTimeout = const Duration(seconds: 15)
      ..autoUncompress = false;
  }

  /// Reads the real size of one download link without saving any media.
  ///
  /// Progressive files answer with `Content-Length` (HEAD, then a one-byte
  /// range GET for CDNs that reject HEAD). HLS sums the chosen variant's
  /// `EXTINF` duration and multiplies by its advertised average bitrate. DASH
  /// reuses the segment planner, so the number matches the file that will
  /// actually be written. `null` means the source did not expose a size; the
  /// sheet then shows a dash instead of inventing one.
  Future<int?> probeDownloadSize({
    required String url,
    required String provider,
    Map<String, String> headers = const <String, String>{},
    String? quality,
    String? language,
    bool isHls = false,
    bool isDash = false,
  }) async {
    final DownloadTask probe = DownloadTask(
      id: 'probe',
      name: 'probe',
      url: url,
      provider: provider,
      quality: quality,
      headers: headers,
      language: language,
    );
    final HttpClient client = _newClient();
    try {
      if (isDash) {
        final ({String text, Uri url}) manifest = await _getDocument(
          client,
          Uri.parse(url),
          probe,
        );
        final DashPlan plan = buildDashPlan(
          manifestText: manifest.text,
          manifestUrl: manifest.url,
          quality: quality,
          audio: language,
        );
        return plan.estimatedBytes > 0 ? plan.estimatedBytes : null;
      }
      if (isHls) {
        final ({String url, String text, int? bandwidth}) resolved =
            await _resolveMediaPlaylist(client, probe);
        final _HlsPlaylist playlist =
            _parseHlsMedia(resolved.text, Uri.parse(resolved.url));
        final int? bandwidth = resolved.bandwidth;
        if (bandwidth == null ||
            bandwidth <= 0 ||
            playlist.durationSeconds <= 0) {
          return null;
        }
        return (bandwidth * playlist.durationSeconds / 8).round();
      }
      final int? size = await _probeProgressiveSize(client, probe);
      return size;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<int?> _probeProgressiveSize(
    HttpClient client,
    DownloadTask task,
  ) async {
    final Uri uri = Uri.parse(task.url);
    try {
      final HttpClientRequest request = await client.headUrl(uri);
      _headers(task).forEach(request.headers.set);
      final HttpClientResponse response = await request.close().timeout(
            const Duration(seconds: 20),
          );
      final int status = response.statusCode;
      final int length = response.contentLength;
      await response.drain<void>();
      if (status >= 200 && status < 300 && length > 0) return length;
    } catch (_) {
      // HEAD is often blocked; a range GET below gets the same answer.
    }
    try {
      final HttpClientRequest request = await client.getUrl(uri);
      _headers(task).forEach(request.headers.set);
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
      final HttpClientResponse response = await request.close().timeout(
            const Duration(seconds: 20),
          );
      final int status = response.statusCode;
      int? total;
      final String? contentRange =
          response.headers.value(HttpHeaders.contentRangeHeader);
      if (contentRange != null) {
        total = int.tryParse(
          RegExp(r'/(\d+)\s*$').firstMatch(contentRange)?.group(1) ?? '',
        );
      }
      if (status == HttpStatus.ok) {
        // A server that ignores Range would stream the whole episode here.
        // Take its Content-Length and drop the connection instead.
        final int length = response.contentLength;
        await response.listen(null).cancel();
        return length > 0 ? length : total;
      }
      await response.drain<void>();
      if (status == HttpStatus.partialContent) return total;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Test seam: drops in-memory tasks and the loader guard so a widget test
  /// can seed SharedPreferences and pump the real screen.
  @visibleForTesting
  void debugReset() {
    _tasks.clear();
    _loaded = false;
    _running = 0;
    _backgroundActive = false;
    _backgroundHold = false;
    _backgroundText = '';
    _backgroundAttempt++;
    _backgroundRetry?.cancel();
    _backgroundRetry = null;
    _resetBackgroundProgress();
  }

  /// Deletes partial output that no saved task points at any more. Android can
  /// kill the app while an episode is downloading, which leaves a half-filled
  /// DASH folder behind; it must not waste storage forever.
  Future<void> _removeOrphanOutputs() async {
    try {
      final Directory root = await getApplicationDocumentsDirectory();
      final Directory dir = Directory(
        '${root.path}${Platform.pathSeparator}downloads',
      );
      final Set<String> keep = <String>{
        for (final DownloadTask task in _tasks)
          // Completed folders play offline; failed/queued folders are partial
          // DASH downloads kept so Retry can resume them instead of starting
          // the whole episode again.
          if (task.status != DownloadStatus.cancelled &&
              task.isDashDownload &&
              task.filePath != null)
            File(task.filePath!).parent.path,
      };
      await removeOrphanDownloadOutputs(dir, keep);
    } catch (_) {
      // Path provider is unavailable in tests, and cleanup is best-effort.
    }
  }

  Future<DownloadTask> start({
    required String url,
    required String name,
    required String provider,
    String? quality,
    Map<String, String> headers = const <String, String>{},
    bool isHls = false,
    bool isDash = false,
    ContentType contentType = ContentType.movieTv,
    String? titleName,
    String? episodeLabel,
    String? posterUrl,
    String? episodePosterUrl,
    String? language,
    List<PlaybackSubtitle> subtitles = const <PlaybackSubtitle>[],
    int? episodeNumber,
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
      isDash: isDash || url.split('?').first.toLowerCase().endsWith('.mpd'),
      contentType: contentType,
      titleName: titleName ?? '',
      episodeLabel: episodeLabel ?? '',
      posterUrl: posterUrl,
      episodePosterUrl: episodePosterUrl,
      language: language,
      subtitles: subtitles,
      episodeNumber: episodeNumber,
      createdAt: DateTime.now(),
    );
    // One row per episode: a real completed file wins, and any older failed
    // attempt for the same title/episode is replaced. A failed DASH folder is
    // reused instead, because its already-downloaded segments are exactly what
    // makes Retry fast. A task that is already running is returned untouched:
    // removing it would orphan its workers while a second copy of the episode
    // races the same files.
    final List<DownloadTask> duplicates = _tasks
        .where((DownloadTask item) => item.downloadKey == task.downloadKey)
        .toList();
    DownloadTask? finished;
    DownloadTask? resumable;
    for (final DownloadTask existing in duplicates) {
      if (existing.status == DownloadStatus.downloading) return existing;
      if (existing.status == DownloadStatus.completed) {
        finished = existing;
        break;
      }
      if (resumable == null &&
          existing.isDashDownload &&
          existing.filePath != null &&
          existing.status != DownloadStatus.cancelled &&
          (existing.quality ?? 'auto') == (task.quality ?? 'auto') &&
          existing.language == task.language &&
          existing.provider == task.provider) {
        resumable = existing;
      }
    }
    if (finished != null) {
      for (final DownloadTask existing in duplicates) {
        if (!identical(existing, finished)) await remove(existing);
      }
      if (task.subtitles.isNotEmpty) {
        finished
          ..subtitles = task.subtitles
          ..episodeNumber = task.episodeNumber ?? finished.episodeNumber;
        await _persist();
        unawaited(_cacheDownloadSubtitles(finished));
      }
      return finished;
    }
    if (resumable != null) {
      for (final DownloadTask existing in duplicates) {
        if (!identical(existing, resumable)) await remove(existing);
      }
      resumable
        ..name = task.name
        ..url = task.url
        ..provider = task.provider
        ..quality = task.quality
        ..headers = task.headers
        ..isHls = task.isHls
        ..isDash = task.isDash
        ..contentType = task.contentType
        ..titleName =
            task.titleName.trim().isEmpty ? resumable.titleName : task.titleName
        ..episodeLabel = task.episodeLabel.trim().isEmpty
            ? resumable.episodeLabel
            : task.episodeLabel
        ..posterUrl = task.posterUrl ?? resumable.posterUrl
        ..episodePosterUrl = task.episodePosterUrl ?? resumable.episodePosterUrl
        ..language = task.language ?? resumable.language
        ..subtitles =
            task.subtitles.isNotEmpty ? task.subtitles : resumable.subtitles
        ..episodeNumber = task.episodeNumber ?? resumable.episodeNumber
        ..status = DownloadStatus.queued
        ..cancelRequested = false
        ..error = null
        ..startedAt = null;
      await _persist();
      notifyListeners();
      _schedule();
      return resumable;
    }
    for (final DownloadTask existing in duplicates) {
      await remove(existing);
    }
    _tasks.insert(0, task);
    await _persist();
    unawaited(_cacheDownloadSubtitles(task));
    notifyListeners();
    _schedule();
    return task;
  }

  /// Copies the provider captions into the same store the player reads, using
  /// the title/episode content key. Offline playback then lists them without a
  /// network call, even after the provider's signed subtitle URLs expire.
  Future<void> _cacheDownloadSubtitles(DownloadTask task) async {
    if (task.subtitles.isEmpty) return;
    final String title = task.titleName.trim();
    if (title.isEmpty) return;
    await cacheProviderSubtitles(
      subtitles: task.subtitles,
      contentKey: subtitleContentKey(title, task.episodeNumber),
      headers: task.headers,
    );
  }

  /// Restarts a failed/cancelled task. DASH keeps its folder and skips the
  /// segments that are already on disk.
  Future<void> retry(DownloadTask task) async {
    if (task.status == DownloadStatus.completed ||
        task.status == DownloadStatus.queued ||
        task.status == DownloadStatus.downloading) {
      return;
    }
    task
      ..status = DownloadStatus.queued
      ..cancelRequested = false
      ..error = null
      ..startedAt = null;
    if (task.isDashDownload && task.filePath != null) {
      if (await File(task.filePath!).exists()) {
        task.receivedBytes = task.downloadedBytes;
      } else {
        task
          ..isDashDownload = false
          ..filePath = null
          ..downloadedBytes = 0
          ..receivedBytes = 0;
      }
    } else {
      task
        ..downloadedBytes = 0
        ..receivedBytes = 0;
    }
    notifyListeners();
    await _persist();
    unawaited(_cacheDownloadSubtitles(task));
    _schedule();
  }

  void cancel(DownloadTask task) {
    if (task.status == DownloadStatus.completed) return;
    task.cancelRequested = true;
    task.status = DownloadStatus.cancelled;
    notifyListeners();
    unawaited(_persist());
    _schedule();
  }

  Future<void> remove(DownloadTask task) async {
    task.cancelRequested = true;
    _tasks.remove(task);
    final String? path = task.filePath;
    if (path != null) {
      final File file = File(path);
      if (task.isDashDownload) {
        final Directory folder = file.parent;
        if (await folder.exists()) {
          try {
            await folder.delete(recursive: true);
          } catch (_) {
            // The folder may be in use by the player; the task is still
            // removed from the list.
          }
        }
      } else if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {
          // The file may be in use by the player; the task is still removed.
        }
      }
    }
    notifyListeners();
    await _persist();
    _schedule();
  }

  Future<void> _run(DownloadTask task) async {
    task.status = DownloadStatus.downloading;
    task.startedAt = DateTime.now();
    notifyListeners();
    try {
      final Directory root = await getApplicationDocumentsDirectory();
      final Directory dir = Directory(
        '${root.path}${Platform.pathSeparator}downloads',
      );
      if (!await dir.exists()) await dir.create(recursive: true);
      final String safe = _safeName(task.name);
      final File target;
      if (task.isDash) {
        target = await _downloadDash(task, dir, safe);
      } else if (task.isHls) {
        target = await _downloadHls(task, dir, safe);
      } else {
        target = File(
          '${dir.path}${Platform.pathSeparator}$safe${_extension(task.url)}',
        );
        task.filePath = target.path;
        await _downloadFile(task, target);
      }
      if (task.cancelRequested) {
        if (task.isDashDownload) {
          final Directory folder = target.parent;
          if (await folder.exists()) await folder.delete(recursive: true);
        } else if (await target.exists()) {
          await target.delete();
        }
        return;
      }
      task.status = DownloadStatus.completed;
      task.receivedBytes = task.isDashDownload
          ? await _directorySize(target.parent)
          : await target.length();
      task.downloadedBytes = task.receivedBytes;
      task.totalBytes = task.receivedBytes;
      task.error = null;
    } catch (error) {
      if (!task.cancelRequested) {
        task.status = DownloadStatus.failed;
        task.error = _message(error);
        // HLS/direct output is a single .part file with no resumable segment
        // map; delete it so Retry starts clean instead of leaking storage.
        if (!task.isDash && task.filePath != null) {
          try {
            final File partial = File('${task.filePath}.part');
            if (await partial.exists()) await partial.delete();
          } catch (_) {
            // The next launch's orphan sweep retries this.
          }
          task
            ..downloadedBytes = 0
            ..receivedBytes = 0;
        }
      }
    }
    notifyListeners();
    _notifyBackgroundProgress(force: true);
    await _persist();
    _syncBackground();
  }

  Future<void> _downloadFile(DownloadTask task, File target) async {
    final File partial = File('${target.path}.part');
    Object? lastError;
    const int maxAttempts = 4;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (task.cancelRequested) break;
      final HttpClient client = _newClient();
      IOSink? sink;
      try {
        int offset = 0;
        try {
          if (await partial.exists()) offset = await partial.length();
        } catch (_) {
          // A locked .part file restarts from zero.
        }
        final HttpClientRequest request =
            await client.getUrl(Uri.parse(task.url));
        _headers(task).forEach(request.headers.set);
        if (offset > 0) {
          request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
        }
        final HttpClientResponse response =
            await request.close().timeout(const Duration(seconds: 30));
        final int status = response.statusCode;
        if (status == HttpStatus.requestedRangeNotSatisfiable) {
          await response.drain<void>();
          if (await partial.exists()) await partial.delete();
          continue;
        }
        if (status < 200 || status >= 300) {
          await response.drain<void>();
          throw HttpException('HTTP $status');
        }
        final bool append = offset > 0 && status == HttpStatus.partialContent;
        if (!append) offset = 0;
        task.totalBytes =
            response.contentLength > 0 ? response.contentLength + offset : null;
        task.receivedBytes = offset;
        task.downloadedBytes = offset;
        sink = partial.openWrite(
          mode: append ? FileMode.append : FileMode.write,
        );
        int lastNotified = offset;
        await for (final List<int> chunk in response) {
          if (task.cancelRequested) break;
          sink.add(chunk);
          task.receivedBytes += chunk.length;
          task.downloadedBytes = task.receivedBytes;
          // One rebuild per half-megabyte keeps the UI smooth without
          // interrupting the socket read loop for every network packet.
          if (task.receivedBytes - lastNotified >= 512 * 1024) {
            lastNotified = task.receivedBytes;
            notifyListeners();
            _notifyBackgroundProgress();
          }
        }
        await sink.flush();
        await sink.close();
        sink = null;
        notifyListeners();
        if (task.cancelRequested) {
          if (await partial.exists()) await partial.delete();
          return;
        }
        if (await target.exists()) await target.delete();
        await partial.rename(target.path);
        return;
      } catch (error) {
        lastError = error;
        if (sink != null) {
          try {
            await sink.close();
          } catch (_) {
            // The response is already broken; the partial stays for resume.
          }
          sink = null;
        }
        if (attempt < maxAttempts) {
          await Future<void>.delayed(Duration(seconds: attempt));
        }
      } finally {
        client.close(force: true);
      }
    }
    if (task.cancelRequested) {
      if (await partial.exists()) await partial.delete();
      return;
    }
    throw lastError ?? const HttpException('Could not download the file.');
  }

  /// Downloads one DASH episode as a folder: a rewritten manifest plus the
  /// init section and every media segment of one video and one audio track.
  /// The folder is played through a tiny loopback HTTP server so ExoPlayer can
  /// use its DASH media source without any network access.
  Future<File> _downloadDash(
    DownloadTask task,
    Directory dir,
    String safe,
  ) async {
    final String suffix =
        task.id.length > 6 ? task.id.substring(task.id.length - 6) : task.id;
    final Directory folder = Directory(
      '${dir.path}${Platform.pathSeparator}$safe-$suffix',
    );
    // A retry/reconnect reuses the folder; a fresh task starts clean.
    final bool resuming = task.isDashDownload && await folder.exists();
    if (!resuming && await folder.exists()) {
      await folder.delete(recursive: true);
    }
    await folder.create(recursive: true);
    final File target = File(
      '${folder.path}${Platform.pathSeparator}manifest.mpd',
    );

    const int maxAttempts = 4;
    Object? lastError;
    int lastDone = 0;
    int lastTotal = 0;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (task.cancelRequested) {
        try {
          if (await folder.exists()) await folder.delete(recursive: true);
        } catch (_) {
          // Cancellation still wins even if the folder is in use.
        }
        throw const _DownloadCancelled();
      }
      final HttpClient client = _newClient();
      try {
        final ({String text, Uri url}) manifest = await _getDocument(
          client,
          Uri.parse(task.url),
          task,
        );
        final DashPlan plan = buildDashPlan(
          manifestText: manifest.text,
          manifestUrl: manifest.url,
          quality: task.quality,
          audio: task.language,
        );
        await target.writeAsString(plan.manifest, flush: true);
        task.filePath = target.path;
        task.isDashDownload = true;
        // Persist the partial folder before the first segment so a process
        // death leaves enough information for the startup resume path.
        await _persist();
        // No bitrate means no honest total; the UI then shows the downloaded
        // MB without a fake percentage.
        task.totalBytes = plan.estimatedBytes > 0 ? plan.estimatedBytes : null;

        // Create every output folder up front so concurrent workers never race
        // each other while writing the first file of a track.
        final Set<String> parents = <String>{
          for (final DashResource resource in plan.resources)
            File(
              '${folder.path}${Platform.pathSeparator}'
              '${resource.relativePath.replaceAll('/', Platform.pathSeparator)}',
            ).parent.path,
        };
        for (final String parent in parents) {
          await Directory(parent).create(recursive: true);
        }

        // Segments saved by an earlier attempt are skipped, so a reconnect
        // resumes at the first missing file instead of restarting the episode.
        final Map<String, File> files = <String, File>{};
        int existingBytes = 0;
        int done = 0;
        for (final DashResource resource in plan.resources) {
          final File file = File(
            '${folder.path}${Platform.pathSeparator}'
            '${resource.relativePath.replaceAll('/', Platform.pathSeparator)}',
          );
          files[resource.relativePath] = file;
          if (!await file.exists()) continue;
          final int length = await file.length();
          if (length <= 0) continue;
          existingBytes += length;
          done++;
        }
        task.downloadedBytes = existingBytes;
        task.receivedBytes = existingBytes;
        lastDone = done;
        lastTotal = plan.resources.length;
        notifyListeners();
        _notifyBackgroundProgress(force: true);

        // A long episode is hundreds of small segment requests. A solo download
        // uses up to sixteen in parallel; batch downloads divide that budget.
        int nextIndex = 0;
        Object? failure;
        Future<void> worker() async {
          while (!task.cancelRequested && failure == null) {
            final int index = nextIndex++;
            if (index >= plan.resources.length) return;
            final DashResource resource = plan.resources[index];
            final File file = files[resource.relativePath]!;
            if (await file.exists() && await file.length() > 0) continue;
            final Uint8List? bytes = await _fetchBytes(
              client,
              resource.url.toString(),
              task,
            );
            if (bytes == null) {
              if (task.cancelRequested) return;
              failure = HttpException(
                'Could not download ${resource.relativePath} '
                '($done of ${plan.resources.length} segments, '
                '${DownloadTask.bytes(task.downloadedBytes)} saved).',
              );
              return;
            }
            // Write beside the target and rename, so a process kill can never
            // leave a truncated segment that the resume scan mistakes for a
            // finished one.
            final File temp = File('${file.path}.part');
            await temp.writeAsBytes(bytes, flush: false);
            try {
              if (await file.exists()) await file.delete();
              await temp.rename(file.path);
            } catch (_) {
              // Storage that rejects atomic replace still gets the bytes.
              await file.writeAsBytes(bytes, flush: true);
              try {
                if (await temp.exists()) await temp.delete();
              } catch (_) {
                // A leftover .part file is ignored by playback and overwritten
                // by the next segment retry.
              }
            }
            task.downloadedBytes += bytes.length;
            task.receivedBytes = task.downloadedBytes;
            // The bitrate estimate can be a little low; keep the bar from
            // sitting at a misleading 100% while more segments are arriving.
            final int? total = task.totalBytes;
            if (total != null && task.downloadedBytes > total) {
              task.totalBytes = task.downloadedBytes;
            }
            done++;
            lastDone = done;
            if (done % 4 == 0) {
              notifyListeners();
              _notifyBackgroundProgress();
            }
          }
        }

        final int workers =
            _workerCount(plan.resources.length, _maxDashWorkers);
        await Future.wait(<Future<void>>[
          for (int index = 0; index < workers; index++) worker(),
        ]);
        if (task.cancelRequested) {
          try {
            if (await folder.exists()) await folder.delete(recursive: true);
          } catch (_) {
            // Cancellation still wins if the folder is held by the player.
          }
          throw const _DownloadCancelled();
        }
        if (failure != null) throw failure!;
        notifyListeners();
        _notifyBackgroundProgress(force: true);
        return target;
      } catch (error) {
        if (task.cancelRequested) {
          try {
            if (await folder.exists()) await folder.delete(recursive: true);
          } catch (_) {
            // Nothing else to clean up.
          }
          throw const _DownloadCancelled();
        }
        lastError = error;
        if (attempt < maxAttempts) {
          // The signed segment URLs may have expired. Sleeping briefly also
          // lets a flaky connection recover before the manifest is fetched
          // again and the remaining files are retried.
          await Future<void>.delayed(
            Duration(seconds: attempt == 1 ? 1 : attempt * 2),
          );
        }
      } finally {
        client.close(force: true);
      }
    }

    int keptBytes = 0;
    try {
      if (await folder.exists()) keptBytes = await _directorySize(folder);
    } catch (_) {
      // The error below is more useful than a failed size probe.
    }
    // A folder that already held segments from an earlier run must survive a
    // failed reconnect; deleting it would throw away the resumable progress
    // that Retry exists to use.
    final bool keepFolder = lastDone > 0 || (resuming && keptBytes > 0);
    if (!keepFolder) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {
        // Best-effort cleanup; the original error is still reported.
      }
      task
        ..isDashDownload = false
        ..filePath = null
        ..downloadedBytes = 0
        ..receivedBytes = 0;
      throw lastError ??
          const HttpException('Could not download the DASH manifest.');
    }
    task
      ..downloadedBytes = keptBytes
      ..receivedBytes = keptBytes;
    final String detail =
        lastError is HttpException ? lastError.message : '$lastError';
    final String saved = lastTotal > 0
        ? '$lastDone of $lastTotal segments '
            '(${DownloadTask.bytes(keptBytes)}) were saved'
        : '${DownloadTask.bytes(keptBytes)} was already saved';
    throw HttpException(
      'Could not finish ${task.episodeKey}. $saved. '
      'Tap Retry to resume. $detail',
    );
  }

  Future<({String text, Uri url})> _getDocument(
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
    Uri finalUri = uri;
    for (final RedirectInfo redirect in response.redirects) {
      finalUri = finalUri.resolveUri(redirect.location);
    }
    final String text = await response.transform(utf8.decoder).join();
    return (text: text, url: finalUri);
  }

  Future<int> _directorySize(Directory dir) async {
    int total = 0;
    await for (final FileSystemEntity entity in dir.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<File> _downloadHls(
    DownloadTask task,
    Directory dir,
    String safe,
  ) async {
    final HttpClient client = _newClient();
    try {
      final ({String url, String text, int? bandwidth}) resolved =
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
      // BANDWIDTH is bits per second; EXTINF sums to the playlist duration in
      // seconds. The result is a close estimate of the finished file size.
      final int sized =
          resolved.bandwidth != null && playlist.durationSeconds > 0
              ? (resolved.bandwidth! * playlist.durationSeconds / 8).round()
              : 0;
      task.totalBytes = sized > 0 ? sized : null;
      task.receivedBytes = 0;
      task.downloadedBytes = 0;

      // Init sections and encryption keys are tiny and shared by many
      // segments. Fetch each unique one once, in parallel, before the media
      // batches start.
      final Map<String, Uint8List?> initSections = <String, Uint8List?>{};
      final Map<String, Uint8List?> keys = <String, Uint8List?>{};
      final List<String> mapUrls = <String>{
        for (final _HlsSegment segment in playlist.segments)
          if (segment.mapUrl != null) segment.mapUrl!,
      }.toList(growable: false);
      final List<String> keyUrls = <String>{
        for (final _HlsSegment segment in playlist.segments)
          if (segment.key != null) segment.key!.url,
      }.toList(growable: false);
      if (mapUrls.isNotEmpty) {
        final List<Uint8List?> fetched = await Future.wait(
          <Future<Uint8List?>>[
            for (final String url in mapUrls) _fetchBytes(client, url, task),
          ],
        );
        for (int index = 0; index < mapUrls.length; index++) {
          initSections[mapUrls[index]] = fetched[index];
        }
      }
      if (keyUrls.isNotEmpty) {
        final List<Uint8List?> fetched = await Future.wait(
          <Future<Uint8List?>>[
            for (final String url in keyUrls) _fetchBytes(client, url, task),
          ],
        );
        for (int index = 0; index < keyUrls.length; index++) {
          keys[keyUrls[index]] = fetched[index];
        }
      }

      final Set<String> writtenMaps = <String>{};
      final IOSink sink = partial.openWrite();
      final int workers =
          _workerCount(playlist.segments.length, _maxHlsWorkers);
      try {
        for (int start = 0;
            start < playlist.segments.length;
            start += workers) {
          if (task.cancelRequested) break;
          final int end = math.min(start + workers, playlist.segments.length);
          // Fetch one batch concurrently, then write it in playlist order so
          // the output stays a valid MPEG-TS/MP4 stream.
          final List<Uint8List?> batch = await Future.wait(
            <Future<Uint8List?>>[
              for (int index = start; index < end; index++)
                _fetchBytes(client, playlist.segments[index].url, task),
            ],
          );
          if (task.cancelRequested) break;
          for (int index = start; index < end; index++) {
            final _HlsSegment segment = playlist.segments[index];
            Uint8List? data = batch[index - start];
            if (data == null) {
              throw HttpException(
                'Segment ${index + 1} of ${playlist.segments.length} '
                'could not be downloaded.',
              );
            }
            final String? mapUrl = segment.mapUrl;
            if (mapUrl != null && writtenMaps.add(mapUrl)) {
              final Uint8List? init = initSections[mapUrl];
              if (init == null) {
                throw const HttpException(
                  'The HLS init segment could not be downloaded.',
                );
              }
              sink.add(init);
              task.downloadedBytes += init.length;
            }
            final _HlsKey? key = segment.key;
            if (key != null) {
              final Uint8List? keyBytes = keys[key.url];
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
            task.downloadedBytes += data.length;
            task.receivedBytes = task.downloadedBytes;
            final int? total = task.totalBytes;
            if (total != null && task.downloadedBytes > total) {
              task.totalBytes = task.downloadedBytes;
            }
            if (index % 4 == 0 || index == end - 1) {
              notifyListeners();
              _notifyBackgroundProgress();
            }
          }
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
  Future<({String url, String text, int? bandwidth})> _resolveMediaPlaylist(
    HttpClient client,
    DownloadTask task,
  ) async {
    Uri current = Uri.parse(task.url);
    int? bandwidth;
    for (int depth = 0; depth < 3; depth++) {
      final String text = await _get(client, current, task);
      final List<_HlsVariant> variants = _parseHlsVariants(text, current);
      if (variants.isEmpty) {
        return (url: current.toString(), text: text, bandwidth: bandwidth);
      }
      final _HlsVariant picked = _pickVariant(variants, task.quality);
      bandwidth = picked.bandwidth;
      current = Uri.parse(picked.url);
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

  /// Fetches a segment (or key) with a few retries. Signed URLs that return
  /// 401/403/404/410 are reported immediately so the caller can refresh the
  /// manifest and get a fresh address instead of hammering a dead link.
  Future<Uint8List?> _fetchBytes(
    HttpClient client,
    String url,
    DownloadTask task, {
    int attempts = 5,
  }) async {
    for (int attempt = 1; attempt <= attempts; attempt++) {
      if (task.cancelRequested) return null;
      try {
        final HttpClientRequest request = await client.getUrl(Uri.parse(url));
        _headers(task).forEach(request.headers.set);
        final HttpClientResponse response =
            await request.close().timeout(const Duration(seconds: 30));
        final int status = response.statusCode;
        if (status >= 200 && status < 300) {
          final BytesBuilder builder = BytesBuilder(copy: false);
          await response
              .forEach(builder.add)
              .timeout(const Duration(seconds: 120));
          return builder.takeBytes();
        }
        await response.drain<void>();
        if (status == 401 || status == 403 || status == 404 || status == 410) {
          return null;
        }
        if (status < 500 && status != 408 && status != 425 && status != 429) {
          return null;
        }
      } catch (_) {
        // Timeout, reset, DNS: exactly what a retry is for.
      }
      if (attempt < attempts) {
        await Future<void>.delayed(
          Duration(milliseconds: math.min(1200 * attempt, 5000)),
        );
      }
    }
    return null;
  }

  Map<String, String> _headers(DownloadTask task) {
    return <String, String>{
      'User-Agent': _userAgent,
      'Accept': '*/*',
      ...task.headers,
      // Segment files are already compressed media. Asking for identity
      // avoids a pointless gzip decode for every one of the hundreds of
      // segment requests in an episode.
      'Accept-Encoding': 'identity',
    };
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final DownloadTask task in _tasks)
          if (task.status != DownloadStatus.cancelled) task.toJson(),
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
  double durationSeconds = 0;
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
      // Average bitrate matches the finished file better than peak bandwidth
      // when the master advertises it; fall back to BANDWIDTH otherwise.
      bandwidth = int.tryParse(
        RegExp(r'AVERAGE-BANDWIDTH=(\d+)').firstMatch(attrs)?.group(1) ??
            RegExp(r'(?:^|,)\s*BANDWIDTH=(\d+)').firstMatch(attrs)?.group(1) ??
            '',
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
    } else if (line.startsWith('#EXTINF:')) {
      final String raw = line.substring('#EXTINF:'.length);
      final int comma = raw.indexOf(',');
      final double? seconds = double.tryParse(
        (comma < 0 ? raw : raw.substring(0, comma)).trim(),
      );
      if (seconds != null && seconds > 0) {
        playlist.durationSeconds += seconds;
      }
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
