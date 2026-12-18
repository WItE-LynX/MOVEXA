import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/sources/extension_host.dart';
import 'package:movexa/features/sources/stream_quality_probe.dart';

const String _dash =
    '<?xml version="1.0"?><MPD><Period><AdaptationSet contentType="video">'
    '<Representation id="v1" mimeType="video/mp4" width="640" height="360" '
    'bandwidth="600000"/>'
    '<Representation id="v2" mimeType="video/mp4" width="1920" height="1080" '
    'bandwidth="5000000"/>'
    '</AdaptationSet><AdaptationSet contentType="audio">'
    '<Representation id="a1" mimeType="audio/mp4" bandwidth="128000">'
    '</Representation></AdaptationSet></Period></MPD>';

const String _hlsMaster = '#EXTM3U\n'
    '#EXT-X-STREAM-INF:BANDWIDTH=800000,RESOLUTION=640x360\n'
    'low.m3u8\n'
    '#EXT-X-STREAM-INF:BANDWIDTH=5000000,RESOLUTION=1920x1080\n'
    'high.m3u8\n';

ExtensionLink _link({
  required String url,
  String? quality,
  bool dash = true,
  bool hls = false,
}) {
  return ExtensionLink(
    url: url,
    name: 'Video',
    isM3u8: hls,
    quality: quality,
    isDash: dash,
  );
}

void main() {
  test('dashHeight picks the tallest video representation', () {
    expect(StreamQualityProbe.dashHeight(_dash), 1080);
  });

  test('dashHeight ignores audio representations that carry a height', () {
    const String audioOnly = '<MPD><Period><AdaptationSet contentType="audio">'
        '<Representation id="a" mimeType="audio/mp4" height="2160"/>'
        '</AdaptationSet></Period></MPD>';
    expect(StreamQualityProbe.dashHeight(audioOnly), isNull);
  });

  test('hlsHeight reads master playlist resolution, not media playlists', () {
    expect(StreamQualityProbe.hlsHeight(_hlsMaster), 1080);
    expect(
      StreamQualityProbe.hlsHeight('#EXTM3U\n#EXTINF:6,\nseg1.ts\n'),
      isNull,
    );
  });

  test('needsProbe targets high labels and resolution-shaped URLs', () {
    expect(
      StreamQualityProbe.needsProbe(
        _link(url: 'https://cdn.example/master.mpd', quality: '1080p'),
      ),
      isTrue,
    );
    expect(
      StreamQualityProbe.needsProbe(
        _link(
          url: 'https://cdn.example/low/480p/1/index.mpd',
          quality: '480p',
        ),
      ),
      isTrue,
    );
    expect(
      StreamQualityProbe.needsProbe(
        _link(url: 'https://cdn.example/master.mpd', quality: '480p'),
      ),
      isFalse,
    );
    expect(
      StreamQualityProbe.needsProbe(
        _link(
          url: 'https://cdn.example/episode.mp4',
          quality: '1080p',
          dash: false,
        ),
      ),
      isFalse,
    );
    expect(
      StreamQualityProbe.needsProbe(
        _link(
          url: 'https://cdn.example/master.m3u8',
          quality: '720p',
          dash: false,
          hls: true,
        ),
      ),
      isTrue,
    );
  });

  test('relabel rewrites a lying DASH label with the real height', () async {
    final ExtensionLink lying = _link(
      url: 'https://cdn.example/low/480p/1/index.mpd',
      quality: '1080p',
    );
    final ExtensionLink plain = _link(
      url: 'https://cdn.example/episode.mp4',
      quality: '1080p',
      dash: false,
    );
    final List<ExtensionLink> result = await StreamQualityProbe.relabel(
      <ExtensionLink>[lying, plain],
      loader: (ExtensionLink link, Duration timeout) async => _dash,
    );
    expect(result[0].quality, '1080p');
    expect(result[1].quality, '1080p');
    expect(result[1].url, 'https://cdn.example/episode.mp4');
  });

  test('relabel labels a fake 1080p mirror as the 480p it serves', () async {
    final ExtensionLink lying = _link(
      url: 'https://cdn.example/low/480p/1/index.mpd',
      quality: '1080p',
    );
    const String manifest = '<MPD><Period><AdaptationSet contentType="video">'
        '<Representation id="v" mimeType="video/mp4" width="854" '
        'height="480"/></AdaptationSet></Period></MPD>';
    final List<ExtensionLink> result = await StreamQualityProbe.relabel(
      <ExtensionLink>[lying],
      loader: (ExtensionLink link, Duration timeout) async => manifest,
    );
    expect(result.single.quality, '480p');
    expect(result.single.url, lying.url);
    expect(result.single.headers, lying.headers);
  });

  test('relabel keeps the label when the manifest cannot be read', () async {
    final ExtensionLink link = _link(
      url: 'https://cdn.example/master.mpd',
      quality: '1080p',
    );
    final List<ExtensionLink> result = await StreamQualityProbe.relabel(
      <ExtensionLink>[link],
      loader: (ExtensionLink link, Duration timeout) async => null,
    );
    expect(result.single.quality, '1080p');
  });

  test('relabel probes HLS masters and preserves order', () async {
    final ExtensionLink hls = _link(
      url: 'https://cdn.example/master.m3u8',
      quality: '1080p',
      dash: false,
      hls: true,
    );
    final ExtensionLink untouched = _link(
      url: 'https://cdn.example/episode.mp4',
      quality: '720p',
      dash: false,
    );
    int calls = 0;
    final List<ExtensionLink> result = await StreamQualityProbe.relabel(
      <ExtensionLink>[hls, untouched],
      loader: (ExtensionLink link, Duration timeout) async {
        calls++;
        return _hlsMaster;
      },
    );
    expect(calls, 1);
    expect(result[0].quality, '1080p');
    expect(result[1].quality, '720p');
  });
}
