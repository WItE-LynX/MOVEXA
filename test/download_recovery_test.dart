import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/download_service.dart';

DownloadTask _task({
  String id = 'dl-1',
  String name = 'Show · Episode 1',
  String url = 'https://cdn.example.com/index.mpd',
  DownloadStatus status = DownloadStatus.queued,
  String? filePath,
  bool isDash = true,
  bool isDashDownload = false,
  String titleName = 'Show',
  String episodeLabel = 'Episode 1',
  String? error,
}) {
  return DownloadTask(
    id: id,
    name: name,
    url: url,
    provider: 'MovieBox',
    isDash: isDash,
    isDashDownload: isDashDownload,
    status: status,
    filePath: filePath,
    titleName: titleName,
    episodeLabel: episodeLabel,
    error: error,
  );
}

void main() {
  test('queued and downloading tasks become failed on a new launch', () {
    final DownloadTask queued = _task(status: DownloadStatus.queued);
    final DownloadTask downloading = _task(status: DownloadStatus.downloading);
    final DownloadTask completed = _task(status: DownloadStatus.completed);
    final DownloadTask failed = _task(status: DownloadStatus.failed)
      ..error = 'The original error';

    expect(
      markInterruptedDownloads(<DownloadTask>[
        queued,
        downloading,
        completed,
        failed,
      ]),
      isTrue,
    );
    for (final DownloadTask task in <DownloadTask>[queued, downloading]) {
      expect(task.status, DownloadStatus.failed);
      expect(task.error, contains('interrupted'));
    }
    expect(completed.status, DownloadStatus.completed);
    expect(failed.error, 'The original error');
  });

  test('an already-finished list reports no change', () {
    expect(
      markInterruptedDownloads(<DownloadTask>[
        _task(status: DownloadStatus.completed),
        _task(status: DownloadStatus.failed),
      ]),
      isFalse,
    );
  });

  test('same title and episode share one download identity', () {
    final DownloadTask first = _task(
      id: 'dl-1',
      name: 'Fool Night · Red Spider Lily · 1080p',
      titleName: 'Fool Night',
      episodeLabel: 'Red Spider Lily',
    );
    final DownloadTask second = _task(
      id: 'dl-2',
      name: 'Fool Night · Red Spider Lily · 480p',
      url: 'https://cdn2.example.com/low/index.mpd',
      titleName: 'Fool Night',
      episodeLabel: 'Red Spider Lily',
    );
    final DownloadTask otherEpisode = _task(
      id: 'dl-3',
      name: 'Fool Night · Episode 2',
      episodeLabel: 'Episode 2',
    );
    expect(first.downloadKey, second.downloadKey);
    expect(first.downloadKey, isNot(otherEpisode.downloadKey));
  });

  test('legacy manifest-only tasks and their files are removed', () async {
    final Directory root =
        await Directory.systemTemp.createTemp('movexa_legacy_');
    addTearDown(() async {
      try {
        await root.delete(recursive: true);
      } catch (_) {
        // Windows can keep a handle briefly; the temp folder is disposable.
      }
    });
    final String sep = Platform.pathSeparator;
    final File manifest =
        File('${root.path}${sep}Fool Night · Red Spider Lily.mpd')
          ..writeAsStringSync('<MPD/>');
    final DownloadTask legacy = _task(
      status: DownloadStatus.completed,
      filePath: manifest.path,
    );
    final DownloadTask real = _task(
      id: 'dl-2',
      status: DownloadStatus.completed,
      filePath: '${root.path}${sep}real${sep}manifest.mpd',
      isDashDownload: true,
    );
    final List<DownloadTask> tasks = <DownloadTask>[legacy, real];

    expect(await removeLegacyManifestTasks(tasks), isTrue);
    expect(tasks, <DownloadTask>[real]);
    expect(manifest.existsSync(), isFalse);
  });

  test('orphan DASH folders, partial files and old .mpd files are removed',
      () async {
    final Directory root =
        await Directory.systemTemp.createTemp('movexa_cleanup_');
    addTearDown(() async {
      try {
        await root.delete(recursive: true);
      } catch (_) {
        // Windows can keep a handle briefly; the temp folder is disposable.
      }
    });
    final String sep = Platform.pathSeparator;
    final Directory keep = Directory('${root.path}${sep}keep')..createSync();
    File('${keep.path}${sep}manifest.mpd').writeAsStringSync('<MPD/>');
    final Directory orphan = Directory('${root.path}${sep}orphan')
      ..createSync();
    File('${orphan.path}${sep}manifest.mpd').writeAsStringSync('<MPD/>');
    final File part = File('${root.path}${sep}movie.mp4.part')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final File oldManifest = File('${root.path}${sep}old.mpd')
      ..writeAsStringSync('<MPD/>');
    final File complete = File('${root.path}${sep}movie.mp4')
      ..writeAsBytesSync(<int>[1, 2, 3]);

    await removeOrphanDownloadOutputs(root, <String>{keep.path});

    expect(keep.existsSync(), isTrue);
    expect(orphan.existsSync(), isFalse);
    expect(part.existsSync(), isFalse);
    expect(oldManifest.existsSync(), isFalse);
    expect(complete.existsSync(), isTrue);
  });
}
