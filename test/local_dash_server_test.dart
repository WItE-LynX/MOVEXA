import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/local_dash_server.dart';

void main() {
  test('serves a downloaded manifest and segments with Range support',
      () async {
    final Directory dir =
        await Directory.systemTemp.createTemp('movexa_dash_test_');
    addTearDown(() async {
      await LocalDashServer.instance.close();
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // Windows may keep a handle briefly; the temp folder is disposable.
      }
    });
    final File manifest =
        File('${dir.path}${Platform.pathSeparator}manifest.mpd')
          ..writeAsStringSync('<MPD type="static"></MPD>');
    final Directory video = Directory('${dir.path}${Platform.pathSeparator}v')
      ..createSync(recursive: true);
    File('${video.path}${Platform.pathSeparator}00001.m4s')
        .writeAsBytesSync(List<int>.filled(1024, 7));

    final String url = await LocalDashServer.instance.serve(manifest.path);
    final HttpClient client = HttpClient();
    addTearDown(() => client.close(force: true));

    final HttpClientResponse manifestResponse =
        await (await client.getUrl(Uri.parse(url))).close();
    expect(manifestResponse.statusCode, HttpStatus.ok);
    expect(
      manifestResponse.headers.contentType?.mimeType,
      'application/dash+xml',
    );
    expect(await utf8.decodeStream(manifestResponse), contains('<MPD'));

    final String segmentUrl = url.replaceFirst('manifest.mpd', 'v/00001.m4s');
    final HttpClientRequest rangeRequest =
        await client.getUrl(Uri.parse(segmentUrl));
    rangeRequest.headers.set(HttpHeaders.rangeHeader, 'bytes=100-199');
    final HttpClientResponse rangeResponse = await rangeRequest.close();
    expect(rangeResponse.statusCode, HttpStatus.partialContent);
    expect(rangeResponse.headers.contentLength, 100);
    expect(
      rangeResponse.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 100-199/1024',
    );
    expect(
      await rangeResponse.fold<int>(
        0,
        (int sum, List<int> chunk) => sum + chunk.length,
      ),
      100,
    );
  });
}
