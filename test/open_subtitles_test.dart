import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/network/network_allowlist.dart';
import 'package:movexa/features/player/open_subtitles_client.dart';
import 'package:movexa/features/player/playback_source.dart';

void main() {
  group('OpenSubtitles parsing', () {
    test('parses the REST search payload and skips malformed rows', () {
      final String raw = jsonEncode(<String, Object?>{
        'total_count': 3,
        'data': <Object?>[
          <String, Object?>{
            'attributes': <String, Object?>{
              'language': 'en',
              'release': 'Movie.2024.1080p.WEB-DL',
              'download_count': 4211,
              'ratings': 7.8,
              'feature_details': <String, Object?>{
                'title': 'Movie',
                'year': 2024,
                'season_number': 1,
                'episode_number': 2,
              },
              'files': <Object?>[
                <String, Object?>{
                  'file_id': 42,
                  'file_name': 'Movie.2024.srt',
                },
              ],
            },
          },
          <String, Object?>{
            'attributes': <String, Object?>{
              'language': 'hi',
              'files': <Object?>[
                <String, Object?>{'file_id': '55', 'file_name': 'Movie.hi.srt'},
              ],
              'feature_details': <String, Object?>{'title': 'Movie'},
            },
          },
          <String, Object?>{
            'attributes': <String, Object?>{'language': 'en'}
          },
          <String, Object?>{'not_attributes': true},
        ],
      });

      final List<OpenSubtitleResult> results =
          OpenSubtitlesClient.parseSearch(raw);

      expect(results.length, 2);
      expect(results.first.fileId, 42);
      expect(results.first.languageLabel, 'English');
      expect(results.first.title, 'Movie.2024.1080p.WEB-DL');
      expect(results.first.year, 2024);
      expect(results.first.season, 1);
      expect(results.first.episode, 2);
      expect(results.first.downloads, 4211);
      expect(results.first.rating, 7.8);
      expect(results.last.fileId, 55);
      expect(results.last.languageLabel, 'Hindi');
      expect(results.last.title, 'Movie');
    });

    test('bad payloads return an empty list instead of throwing', () {
      expect(OpenSubtitlesClient.parseSearch('not json'), isEmpty);
      expect(OpenSubtitlesClient.parseSearch('{}'), isEmpty);
      expect(OpenSubtitlesClient.parseSearch('{"data":"x"}'), isEmpty);
    });

    test('language labels cover the common subtitle languages', () {
      expect(OpenSubtitleResult.languageName('en'), 'English');
      expect(OpenSubtitleResult.languageName('HI'), 'Hindi');
      expect(OpenSubtitleResult.languageName('ja'), 'Japanese');
      expect(OpenSubtitleResult.languageName('pt'), 'Portuguese');
      expect(OpenSubtitleResult.languageName(''), 'Unknown');
      expect(OpenSubtitleResult.languageName('xx'), 'XX');
    });
  });

  group('OpenSubtitles network guard', () {
    test('API host only accepts https on the default port', () {
      expect(
        NetworkAllowlist.isOpenSubtitlesApi(
          Uri.parse('https://api.opensubtitles.com/api/v1/subtitles'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesApi(
          Uri.parse('http://api.opensubtitles.com/api/v1/subtitles'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesApi(
          Uri.parse('https://api.opensubtitles.com:8443/api/v1/subtitles'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesApi(
          Uri.parse('https://api.opensubtitles.com.evil.test/v1'),
        ),
        isFalse,
      );
    });

    test('download links stay on the official domains', () {
      expect(
        NetworkAllowlist.isOpenSubtitlesDownload(
          Uri.parse('https://dl.opensubtitles.org/en/subtitle/42.srt'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesDownload(
          Uri.parse('https://opensubtitles.com/file.srt'),
        ),
        isTrue,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesDownload(
          Uri.parse('https://opensubtitles.org.evil.test/file.srt'),
        ),
        isFalse,
      );
      expect(
        NetworkAllowlist.isOpenSubtitlesDownload(
          Uri.parse('http://dl.opensubtitles.org/file.srt'),
        ),
        isFalse,
      );
    });

    test('the URL builder only produces the REST API root', () {
      final Uri uri = NetworkAllowlist.openSubtitlesApi(
        '/subtitles',
        <String, String>{'query': 'Movie', 'languages': 'en'},
      );
      expect(uri.scheme, 'https');
      expect(uri.host, NetworkAllowlist.openSubtitlesApiHost);
      expect(uri.path, '/api/v1/subtitles');
      expect(uri.queryParameters['query'], 'Movie');
      expect(
        () => NetworkAllowlist.openSubtitlesApi('https://evil.test/x'),
        throwsArgumentError,
      );
    });
  });

  group('4K source selection', () {
    const List<PlaybackSource> ladder = <PlaybackSource>[
      PlaybackSource(
        url: 'https://example.com/1080-hindi.mp4',
        name: '1080p Hindi',
        quality: '1080p',
        audio: 'Hindi',
      ),
      PlaybackSource(
        url: 'https://example.com/2160-english.mp4',
        name: '2160p English',
        quality: '2160p',
        audio: 'English',
      ),
      PlaybackSource(
        url: 'https://example.com/2160-hindi.mp4',
        name: '2160p Hindi',
        quality: '2160p',
        audio: 'Hindi',
      ),
      PlaybackSource(
        url: 'https://example.com/720.mp4',
        name: '720p',
        quality: '720p',
      ),
    ];

    test('4K and UHD labels resolve to 2160p', () {
      expect(PlaybackSource.qualityDisplay('2160p'), '4K');
      expect(PlaybackSource.qualityDisplay('4K'), '4K');
      expect(PlaybackSource.qualityDisplay('1080p'), '1080p');
      expect(PlaybackSource.heightOf('4K'), 2160);
      expect(PlaybackSource.heightOf('UHD'), 2160);
      expect(PlaybackSource.heightOf('Auto'), isNull);
    });

    test('best native 4K mirror prefers the current audio language', () {
      expect(PlaybackSource.bestUhdIndex(ladder, audio: 'Hindi'), 2);
      expect(PlaybackSource.bestUhdIndex(ladder, audio: 'English'), 1);
      expect(
        PlaybackSource.bestUhdIndex(
          const <PlaybackSource>[
            PlaybackSource(
              url: 'https://example.com/1080.mp4',
              name: '1080p',
              quality: '1080p',
            ),
          ],
        ),
        -1,
      );
    });

    test('quality display never rewrites unknown labels', () {
      expect(PlaybackSource.qualityDisplay('Auto'), 'Auto');
      expect(PlaybackSource.qualityDisplay('360p'), '360p');
    });
  });
}
