import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/downloads/download_link_picker.dart';
import 'package:movexa/features/sources/extension_host.dart';

ExtensionLink _link(
  String url, {
  String name = 'MovieBox',
  String? quality,
  bool hls = false,
  bool dash = false,
  bool m3u8 = false,
  String? drmKid,
  String? drmKey,
}) {
  return ExtensionLink(
    url: url,
    name: name,
    isM3u8: hls || m3u8,
    quality: quality,
    isDash: dash,
    drmKid: drmKid,
    drmKey: drmKey,
  );
}

void main() {
  test('same quality prefers HLS over DASH', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link('https://x/video.mpd', quality: '720p', dash: true),
        _link('https://x/video.m3u8', quality: '720p', m3u8: true),
      ],
      quality: '720p',
    );
    expect(choice?.format, DownloadLinkFormat.hls);
    expect(choice?.link.url, 'https://x/video.m3u8');
  });

  test('requested 1080p beats a lower HLS mirror', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link('https://x/720.m3u8', quality: '720p', m3u8: true),
        _link('https://x/1080.mpd', quality: '1080p', dash: true),
      ],
      quality: '1080p',
    );
    expect(choice?.format, DownloadLinkFormat.dash);
    expect(choice?.link.quality, '1080p');
  });

  test('auto prefers the highest resolution', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link('https://x/480.mp4', quality: '480p'),
        _link('https://x/720.m3u8', quality: '720p', m3u8: true),
        _link('https://x/1080.mpd', quality: '1080p', dash: true),
      ],
      quality: 'auto',
    );
    expect(choice?.link.quality, '1080p');
    expect(choice?.format, DownloadLinkFormat.dash);
  });

  test('a chosen language outranks a higher English resolution', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link('https://x/eng-1080.mp4',
            name: 'English 1080p', quality: '1080p'),
        _link(
          'https://x/hin-480.mp4',
          name: 'Hindi 480p',
          quality: '480p',
        ),
      ],
      quality: 'auto',
      audio: 'Hindi',
    );
    expect(choice?.link.name, 'Hindi 480p');
  });

  test('DRM links are never picked', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link(
          'https://x/drm.mpd',
          quality: '1080p',
          dash: true,
          drmKid: 'kid',
          drmKey: 'key',
        ),
      ],
      quality: '1080p',
    );
    expect(choice, isNull);
  });

  test('torrents and magnets are ignored', () {
    final DownloadLinkChoice? choice = pickDownloadLink(
      <ExtensionLink>[
        _link('https://x/movie.torrent', quality: '1080p'),
        _link('magnet:?xt=urn:btih:abc', quality: '1080p'),
      ],
      quality: '1080p',
    );
    expect(choice, isNull);
  });

  test('format detection understands query strings and flags', () {
    expect(
      downloadFormatOf(_link('https://x/a.mpd?token=1')),
      DownloadLinkFormat.dash,
    );
    expect(
      downloadFormatOf(_link('https://x/a.m3u8?token=1')),
      DownloadLinkFormat.hls,
    );
    expect(
      downloadFormatOf(_link('https://x/a.mp4?token=1')),
      DownloadLinkFormat.progressive,
    );
  });
}
