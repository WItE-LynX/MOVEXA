import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/dash_download.dart';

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

void main() {
  final Uri manifestUrl = Uri.parse('https://cdn.example.com/show/index.mpd');

  test('keeps one video and one audio track and maps every segment', () {
    final DashPlan plan = buildDashPlan(
      manifestText: _mpd,
      manifestUrl: manifestUrl,
      quality: '480p',
      audio: 'English',
    );
    expect(plan.segmentCount, 6);
    expect(plan.resources.length, 8);
    expect(
      plan.resources.first.url,
      Uri.parse('https://cdn.example.com/show/init-v480.m4s'),
    );
    expect(plan.resources.first.relativePath, 'v/init.m4s');
    expect(plan.resources[1].relativePath, 'v/00001.m4s');
    expect(
      plan.resources[1].url,
      Uri.parse('https://cdn.example.com/show/seg-v480-00001.m4s'),
    );
    expect(plan.duration, const Duration(seconds: 12));
    final String audioInit = plan.resources
        .firstWhere((DashResource item) => item.relativePath == 'a/init.m4s')
        .url
        .toString();
    expect(audioInit, 'https://cdn.example.com/show/init-a1.m4s');
  });

  test('auto quality chooses the highest resolution', () {
    final DashPlan plan = buildDashPlan(
      manifestText: _mpd,
      manifestUrl: manifestUrl,
      quality: 'auto',
    );
    expect(
      plan.resources.any(
        (DashResource item) => item.url.toString().contains('seg-v1080'),
      ),
      isTrue,
    );
  });

  test('estimates the finished size from bitrate and duration', () {
    final DashPlan plan = buildDashPlan(
      manifestText: _mpd,
      manifestUrl: manifestUrl,
      quality: '480p',
    );
    expect(
      plan.estimatedBytes,
      ((300000 * 12 / 8) + (128000 * 12 / 8)).round(),
    );
    expect(plan.duration, const Duration(seconds: 12));
  });

  test('rewritten manifest points only at local files', () {
    final DashPlan plan = buildDashPlan(
      manifestText: _mpd,
      manifestUrl: manifestUrl,
    );
    expect(plan.manifest, contains('media="v/\$Number%05d\$.m4s"'));
    expect(plan.manifest, contains('initialization="v/init.m4s"'));
    expect(plan.manifest, contains('media="a/\$Number%05d\$.m4s"'));
    expect(plan.manifest, contains('initialization="a/init.m4s"'));
    expect(plan.manifest, isNot(contains('cdn.example.com')));
  });

  test('rejects live manifests', () {
    final String live = _mpd.replaceFirst('type="static"', 'type="dynamic"');
    expect(
      () => buildDashPlan(manifestText: live, manifestUrl: manifestUrl),
      throwsA(
        isA<DashUnsupported>().having(
          (DashUnsupported error) => error.message,
          'message',
          contains('Live DASH'),
        ),
      ),
    );
  });

  test('rejects DRM-protected tracks', () {
    final String drm = _mpd
        .replaceFirst(
          '<Representation id="v480"',
          '<ContentProtection schemeIdUri="urn:uuid:edef8ba9-79d6-4ace-a3c8-'
              '27dcd51d21ed"></ContentProtection><Representation id="v480"',
        )
        .replaceFirst(
          '<Representation id="v1080"',
          '<ContentProtection schemeIdUri="urn:uuid:edef8ba9-79d6-4ace-a3c8-'
              '27dcd51d21ed"></ContentProtection><Representation id="v1080"',
        );
    expect(
      () => buildDashPlan(manifestText: drm, manifestUrl: manifestUrl),
      throwsA(
        isA<DashUnsupported>().having(
          (DashUnsupported error) => error.message,
          'message',
          contains('DRM'),
        ),
      ),
    );
  });

  test('expands segment time placeholders', () {
    const String timed = '''
<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"
     mediaPresentationDuration="PT8S">
  <Period>
    <AdaptationSet contentType="video" mimeType="video/mp4">
      <Representation id="v" bandwidth="1000" width="640" height="360">
        <SegmentTemplate timescale="1000" initialization="init-\$Time\$.m4s"
            media="seg-\$Time\$.m4s">
          <SegmentTimeline><S t="0" d="4000"></S><S d="4000"></S></SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
    <AdaptationSet contentType="audio" mimeType="audio/mp4">
      <Representation id="a" bandwidth="128">
        <SegmentTemplate timescale="1000" initialization="a-init.m4s"
            media="a-\$Number\$.m4s">
          <SegmentTimeline><S t="0" d="4000"></S><S d="4000"></S></SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
  </Period>
</MPD>
''';
    final DashPlan plan = buildDashPlan(
      manifestText: timed,
      manifestUrl: Uri.parse('https://cdn.example.com/a/b/index.mpd'),
    );
    expect(
      plan.resources.first.url,
      Uri.parse('https://cdn.example.com/a/b/init-0.m4s'),
    );
    expect(
      plan.resources[1].url,
      Uri.parse('https://cdn.example.com/a/b/seg-0.m4s'),
    );
    expect(
      plan.resources[2].url,
      Uri.parse('https://cdn.example.com/a/b/seg-4000.m4s'),
    );
  });

  test('resolves relative BaseURL levels', () {
    final String base = _mpd.replaceFirst(
      '<Period id="0">',
      '<BaseURL>files/</BaseURL><Period id="0">',
    );
    final DashPlan plan = buildDashPlan(
      manifestText: base,
      manifestUrl: manifestUrl,
      quality: '480p',
    );
    expect(
      plan.resources.first.url,
      Uri.parse('https://cdn.example.com/show/files/init-v480.m4s'),
    );
  });

  test('repeats timeline entries and carries the segment number forward', () {
    const String repeated = '''
<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"
     mediaPresentationDuration="PT4S">
  <Period>
    <AdaptationSet contentType="video" mimeType="video/mp4">
      <Representation id="2" bandwidth="350000" width="854" height="480">
        <SegmentTemplate timescale="24000" startNumber="7"
            initialization="init-stream\$RepresentationID\$.m4s"
            media="chunk-stream\$RepresentationID\$-\$Number%05d\$.m4s">
          <SegmentTimeline>
            <S t="0" d="24000"></S>
            <S d="24000" r="2"></S>
            <S d="12000"></S>
          </SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
    <AdaptationSet contentType="audio" mimeType="audio/mp4" lang="eng">
      <Representation id="3" bandwidth="128000">
        <SegmentTemplate timescale="24000" initialization="init-stream3.m4s"
            media="chunk-stream3-\$Number%05d\$.m4s">
          <SegmentTimeline><S t="0" d="96000"></S></SegmentTimeline>
        </SegmentTemplate>
      </Representation>
    </AdaptationSet>
  </Period>
</MPD>
''';
    final DashPlan plan = buildDashPlan(
      manifestText: repeated,
      manifestUrl: manifestUrl,
    );
    expect(plan.segmentCount, 6);
    expect(
      plan.resources[1].url,
      Uri.parse('https://cdn.example.com/show/chunk-stream2-00007.m4s'),
    );
    expect(
      plan.resources[4].url,
      Uri.parse('https://cdn.example.com/show/chunk-stream2-00010.m4s'),
    );
    expect(plan.manifest, contains('t="96000" d="12000"'));
    expect(plan.duration, const Duration(milliseconds: 4500));
  });
}
