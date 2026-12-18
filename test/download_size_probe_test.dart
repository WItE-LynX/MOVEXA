import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/download_service.dart';

const String _mpd = '''
<?xml version="1.0" encoding="utf-8"?>
<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"
     mediaPresentationDuration="PT12S" minBufferTime="PT2S">
  <Period id="0">
    <AdaptationSet contentType="video" mimeType="video/mp4">
      <Representation id="v480" bandwidth="300000" width="854" height="480"
          codecs="avc1.4d401f">
        <SegmentTemplate timescale="1000" initialization="init-v480.m4s"
            media="seg-v480-\$Number%05d\$.m4s" startNumber="1">
          <SegmentTimeline>
            <S t="0" d="4000"></S><S d="4000"></S><S d="4000"></S>
          </SegmentTimeline>
        </SegmentTemplate>
      </Representation>
      <Representation id="v1080" bandwidth="900000" width="1920"
          height="1080" codecs="avc1.640028">
        <SegmentTemplate timescale="1000" initialization="init-v1080.m4s"
            media="seg-v1080-\$Number%05d\$.m4s" startNumber="1">
          <SegmentTimeline>
            <S t="0" d="4000"></S><S d="4000"></S><S d="4000"></S>
          </SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
    <AdaptationSet contentType="audio" mimeType="audio/mp4" lang="eng">
      <Representation id="a1" bandwidth="128000" codecs="mp4a.40.2">
        <SegmentTemplate timescale="1000" initialization="init-a1.m4s"
            media="seg-a1-\$Number%05d\$.m4s" startNumber="1">
          <SegmentTimeline>
            <S t="0" d="4000"></S><S d="4000"></S><S d="4000"></S>
          </SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
  </Period>
</MPD>
''';

const String _master = '''
#EXTM3U
#EXT-X-STREAM-INF:BANDWIDTH=500000,AVERAGE-BANDWIDTH=400000,RESOLUTION=640x360
low.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=2500000,AVERAGE-BANDWIDTH=2000000,RESOLUTION=1280x720
high.m3u8
''';

const String _media = '''
#EXTM3U
#EXT-X-TARGETDURATION:10
#EXTINF:10,
seg1.ts
#EXTINF:10,
seg2.ts
#EXT-X-ENDLIST
''';

void main() {
  late HttpServer server;
  late String base;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://${server.address.host}:${server.port}';
    server.listen((HttpRequest request) async {
      final HttpResponse response = request.response;
      switch (request.uri.path) {
        case '/video.mp4':
          if (request.method == 'HEAD') {
            response.headers.set(
              HttpHeaders.contentLengthHeader,
              '${312 * 1024 * 1024}',
            );
          } else {
            response
              ..statusCode = HttpStatus.partialContent
              ..headers.set(
                HttpHeaders.contentRangeHeader,
                'bytes 0-0/${312 * 1024 * 1024}',
              )
              ..headers.contentLength = 1
              ..add(<int>[0]);
          }
          break;
        case '/head-blocked.mp4':
          if (request.method == 'HEAD') {
            response.statusCode = HttpStatus.methodNotAllowed;
          } else {
            response
              ..statusCode = HttpStatus.partialContent
              ..headers.set(
                HttpHeaders.contentRangeHeader,
                'bytes 0-0/52428800',
              )
              ..headers.contentLength = 1
              ..add(<int>[0]);
          }
          break;
        case '/master.m3u8':
          response.write(_master);
          break;
        case '/low.m3u8':
        case '/high.m3u8':
          response.write(_media);
          break;
        case '/manifest.mpd':
          response.headers.contentType = ContentType('application', 'dash+xml');
          response.write(_mpd);
          break;
        default:
          response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('probes a progressive file through HEAD', () async {
    final int? size = await DownloadService.instance.probeDownloadSize(
      url: '$base/video.mp4',
      provider: 'test',
    );
    expect(size, 312 * 1024 * 1024);
  });

  test('falls back to a range GET when HEAD is blocked', () async {
    final int? size = await DownloadService.instance.probeDownloadSize(
      url: '$base/head-blocked.mp4',
      provider: 'test',
    );
    expect(size, 52428800);
  });

  test('sizes the HLS variant chosen for the requested quality', () async {
    final int? size = await DownloadService.instance.probeDownloadSize(
      url: '$base/master.m3u8',
      provider: 'test',
      quality: '720p',
      isHls: true,
    );
    // 2,000,000 bps average × 20 s ÷ 8.
    expect(size, 5000000);
  });

  test('sizes HLS with the top variant when auto sends no quality', () async {
    final int? size = await DownloadService.instance.probeDownloadSize(
      url: '$base/master.m3u8',
      provider: 'test',
      quality: null,
      isHls: true,
    );
    expect(size, 5000000);
  });

  test('sizes DASH with the same plan the downloader writes', () async {
    final int? size = await DownloadService.instance.probeDownloadSize(
      url: '$base/manifest.mpd',
      provider: 'test',
      quality: '480p',
      isDash: true,
    );
    // 300,000 bps video + 128,000 bps audio over 12 s.
    expect(size, 642000);
  });
}
