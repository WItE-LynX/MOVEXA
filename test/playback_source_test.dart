import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/player/playback_source.dart';

void main() {
  const PlaybackSource hindi1080 = PlaybackSource(
    url: 'https://cdn.example/hindi-1080.mpd',
    name: 'MovieBox DASH Hindi Audio',
    quality: '1080p',
    audio: 'Hindi',
    isDash: true,
  );
  const PlaybackSource original720 = PlaybackSource(
    url: 'https://cdn.example/original-720.m3u8',
    name: 'MovieBox HLS Original Audio',
    quality: '720p',
    audio: 'Original',
    isHls: true,
    isM3u8: true,
  );
  const PlaybackSource hindi480 = PlaybackSource(
    url: 'https://cdn.example/hindi-480.mp4',
    name: 'Hindi 480',
  );

  test('quality labels are normalized for the picker', () {
    expect(PlaybackSource.normalizeQuality('1080'), '1080p');
    expect(PlaybackSource.normalizeQuality('HD 720'), '720p');
    expect(PlaybackSource.normalizeQuality('Auto'), 'Auto');
    expect(PlaybackSource.normalizeQuality(null), isNull);
  });

  test('default quality and audio choose the matching mirror', () {
    final int index = PlaybackSource.bestMatchIndex(
      const <PlaybackSource>[original720, hindi1080, hindi480],
      quality: '1080p',
      audio: 'Hindi',
    );
    expect(index, 1);
  });

  test('unknown audio falls back to the closest quality', () {
    final int index = PlaybackSource.bestMatchIndex(
      const <PlaybackSource>[hindi480, original720, hindi1080],
      quality: '720p',
    );
    expect(index, 1);
  });

  test('quality ladder is highest first and audio tracks are unique', () {
    final List<PlaybackSource> sources = <PlaybackSource>[
      hindi480,
      original720,
      hindi1080,
    ];
    expect(
      PlaybackSource.qualityLadder(sources),
      <String>['1080p', '720p', 'Auto'],
    );
    expect(
      PlaybackSource.audioTracks(sources),
      <String>['Hindi', 'Original'],
    );
  });

  test('audio is inferred from the provider link name', () {
    expect(PlaybackSource.inferAudio('MovieBox DASH Hindi Audio'), 'Hindi');
    expect(PlaybackSource.inferAudio('Original Audio · 720p'), 'Original');
    expect(PlaybackSource.inferAudio('MovieBox DASH'), isNull);
  });

  test('source detail label joins quality, format and audio', () {
    expect(hindi1080.detailLabel, '1080p · DASH · Hindi');
    expect(original720.detailLabel, '720p · HLS · Original');
    expect(hindi480.formatLabel, 'MP4');
  });

  test('headers and referer are merged for playback requests', () {
    const PlaybackSource source = PlaybackSource(
      url: 'https://cdn.example/video.m3u8',
      name: 'Stream',
      headers: <String, String>{'User-Agent': 'MOVEXA'},
      referer: 'https://provider.example/',
    );
    expect(source.requestHeaders['User-Agent'], 'MOVEXA');
    expect(source.requestHeaders['Referer'], 'https://provider.example/');
  });
}
