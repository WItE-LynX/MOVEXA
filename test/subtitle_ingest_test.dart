import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/features/downloads/download_service.dart';
import 'package:movexa/features/player/playback_source.dart';
import 'package:movexa/features/player/subtitle_ingest.dart';

void main() {
  test('subtitle content keys match streaming and downloads', () {
    expect(subtitleContentKey('  The Show  ', 3), 'the show|3');
    expect(subtitleContentKey('Movie', null), 'movie|0');
    expect(subtitleContentKey('', null), 'local|0');
  });

  test('English subtitle labels are recognised', () {
    for (final String label in <String>[
      'English',
      'English SDH',
      'en',
      'en-US',
      'eng',
    ]) {
      expect(isEnglishSubtitle(label), isTrue, reason: label);
    }
    for (final String label in <String>['Hindi', 'Tamil', 'spa', '']) {
      expect(isEnglishSubtitle(label), isFalse, reason: label);
    }
  });

  test('download task keeps subtitle metadata across a JSON round trip', () {
    final DownloadTask task = DownloadTask(
      id: 'dl-1',
      name: 'The Show · Episode 3',
      url: 'https://cdn.test/video.m3u8',
      provider: 'test',
      contentType: ContentType.movieTv,
      titleName: 'The Show',
      episodeLabel: 'Episode 3',
      episodeNumber: 3,
      subtitles: const <PlaybackSubtitle>[
        PlaybackSubtitle(url: 'https://cdn.test/en.srt', lang: 'English'),
        PlaybackSubtitle(url: 'https://cdn.test/hi.srt', lang: 'Hindi'),
      ],
    );

    final DownloadTask? restored = DownloadTask.fromJson(task.toJson());
    expect(restored, isNotNull);
    expect(restored!.episodeNumber, 3);
    expect(restored.subtitles.length, 2);
    expect(restored.subtitles.first.lang, 'English');
    expect(restored.subtitles.last.url, 'https://cdn.test/hi.srt');
  });

  test('older download JSON without subtitle fields still parses', () {
    final DownloadTask? restored = DownloadTask.fromJson(<String, Object?>{
      'id': 'dl-old',
      'name': 'Old · Episode 1',
      'url': 'https://cdn.test/old.mp4',
      'provider': 'test',
      'episodeLabel': 'Episode 1',
      'createdAt': DateTime(2026).toIso8601String(),
    });
    expect(restored, isNotNull);
    expect(restored!.subtitles, isEmpty);
    expect(restored.episodeNumber, isNull);
  });
}
