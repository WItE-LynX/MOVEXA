import 'dart:math' as math;

import 'package:xml/xml.dart';

/// Raised when a DASH manifest cannot be turned into a real offline download.
class DashUnsupported implements Exception {
  const DashUnsupported(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One file that must be fetched for an offline DASH episode.
class DashResource {
  const DashResource({required this.url, required this.relativePath});

  /// Absolute remote address, resolved against the final manifest URL.
  final Uri url;

  /// Path inside the download folder (and inside the local manifest).
  final String relativePath;
}

/// Everything needed to save and later play one DASH episode offline.
class DashPlan {
  const DashPlan({
    required this.manifest,
    required this.resources,
    required this.segmentCount,
    this.duration,
    this.estimatedBytes = 0,
  });

  /// Rewritten MPD whose segment paths point at [resources].
  final String manifest;

  /// Init sections and media segments, in download order.
  final List<DashResource> resources;

  /// Number of media segments (init files excluded) for progress labels.
  final int segmentCount;

  /// Approximate presentation length taken from the chosen video timeline.
  final Duration? duration;

  /// Expected size of the finished video + audio tracks, derived from the
  /// manifest bandwidth and duration. It is only an estimate, but it is close
  /// enough to show a real "downloaded / total MB" progress line while the
  /// thousands of DASH segments are still arriving.
  final int estimatedBytes;
}

/// Builds an offline plan for a static, non-DRM DASH manifest.
///
/// One video representation and one audio representation are kept, all other
/// representations are stripped, and every segment gets a local name. The
/// rewritten manifest therefore plays without touching the network again.
DashPlan buildDashPlan({
  required String manifestText,
  required Uri manifestUrl,
  String? quality,
  String? audio,
}) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(manifestText);
  } on XmlException catch (error) {
    throw DashUnsupported('Invalid DASH manifest: ${error.message}');
  }
  final XmlElement root = document.rootElement;
  if (root.name.local != 'MPD') {
    throw const DashUnsupported('The link is not a DASH manifest.');
  }
  final String type = (_attr(root, 'type') ?? 'static').toLowerCase();
  if (type == 'dynamic') {
    throw const DashUnsupported(
      'Live DASH streams cannot be downloaded for offline playback.',
    );
  }
  final List<XmlElement> periods = _kids(root, 'Period');
  if (periods.isEmpty) {
    throw const DashUnsupported('The DASH manifest has no playback period.');
  }
  final XmlElement period = periods.first;
  final Uri mpdBase = _resolveBase(manifestUrl, root);
  final Uri periodBase = _resolveBase(mpdBase, period);
  final Duration? periodDuration = _parseDuration(_attr(period, 'duration')) ??
      _parseDuration(_attr(root, 'mediaPresentationDuration'));

  final List<_DashTrack> videoTracks = <_DashTrack>[];
  final List<_DashTrack> audioTracks = <_DashTrack>[];
  bool sawProtectedTrack = false;

  for (final XmlElement adaptation in _kids(period, 'AdaptationSet')) {
    final String kind = _kindOf(adaptation);
    if (kind != 'video' && kind != 'audio') continue;
    final bool adaptationDrm = _hasContentProtection(adaptation);
    final Uri adaptationBase = _resolveBase(periodBase, adaptation);
    for (final XmlElement representation
        in _kids(adaptation, 'Representation')) {
      if (adaptationDrm || _hasContentProtection(representation)) {
        sawProtectedTrack = true;
        continue;
      }
      final Uri representationBase = _resolveBase(
        adaptationBase,
        representation,
      );
      final _DashTemplate? template = _templateFor(
        adaptation,
        representation,
        representationBase,
      );
      if (template == null) continue;
      final String id = _attr(representation, 'id') ?? '${videoTracks.length}';
      final int bandwidth =
          int.tryParse(_attr(representation, 'bandwidth') ?? '') ?? 0;
      final int? width = int.tryParse(_attr(representation, 'width') ?? '') ??
          int.tryParse(_attr(adaptation, 'maxWidth') ?? '');
      final int? height = int.tryParse(_attr(representation, 'height') ?? '') ??
          int.tryParse(_attr(adaptation, 'maxHeight') ?? '');
      final String? codecs =
          _attr(representation, 'codecs') ?? _attr(adaptation, 'codecs');
      final String mime = _attr(representation, 'mimeType') ??
          _attr(adaptation, 'mimeType') ??
          (kind == 'video' ? 'video/mp4' : 'audio/mp4');
      final String? lang = _attr(representation, 'lang') ??
          _attr(adaptation, 'lang') ??
          _attr(adaptation, 'label');
      final List<_DashSegment> segments;
      try {
        segments = _expandSegments(
          template,
          id: id,
          bandwidth: bandwidth,
          periodDuration: periodDuration,
        );
      } on DashUnsupported {
        continue;
      }
      if (segments.isEmpty) continue;
      final String? samplingRate = _attr(representation, 'audioSamplingRate');
      final XmlElement? channel =
          _kid(representation, 'AudioChannelConfiguration') ??
              _kid(adaptation, 'AudioChannelConfiguration');
      final _DashTrack track = _DashTrack(
        kind: kind,
        initUrl: _segmentUri(
          template.base,
          template.initialization,
          id,
          bandwidth,
          template.startNumber,
          0,
        ),
        bandwidth: bandwidth,
        width: width,
        height: height,
        codecs: codecs,
        mimeType: mime,
        lang: lang,
        samplingRate: samplingRate,
        channelAttributes: channel == null ? null : _attributes(channel),
        template: template,
        segments: segments,
      );
      if (kind == 'video') {
        videoTracks.add(track);
      } else {
        audioTracks.add(track);
      }
    }
  }

  if (videoTracks.isEmpty || audioTracks.isEmpty) {
    if (sawProtectedTrack) {
      throw const DashUnsupported(
        'This stream is DRM-protected and cannot be downloaded.',
      );
    }
    throw const DashUnsupported(
      'This DASH stream has no downloadable video and audio pair.',
    );
  }

  final _DashTrack video = _pickVideo(videoTracks, quality);
  final _DashTrack audioTrack = _pickAudio(audioTracks, audio);
  final List<DashResource> resources = <DashResource>[];
  final int videoDurationMs = _trackDurationMs(video);
  final int audioDurationMs = _trackDurationMs(audioTrack);
  final Duration? duration = videoDurationMs <= 0 && audioDurationMs <= 0
      ? null
      : Duration(milliseconds: math.max(videoDurationMs, audioDurationMs));

  final String localManifest = _buildLocalManifest(
    video: video,
    audio: audioTrack,
    duration: duration,
    resources: resources,
  );

  return DashPlan(
    manifest: localManifest,
    resources: resources,
    segmentCount: video.segments.length + audioTrack.segments.length,
    duration: duration,
    estimatedBytes:
        _estimatedTrackBytes(video) + _estimatedTrackBytes(audioTrack),
  );
}

/// Bitrate (bits per second) times the track length in milliseconds, divided
/// by 8000, gives the expected byte count of that track.
int _estimatedTrackBytes(_DashTrack track) {
  if (track.bandwidth <= 0) return 0;
  final int durationMs = _trackDurationMs(track);
  if (durationMs <= 0) return 0;
  return (track.bandwidth * durationMs / 8000).round();
}

_DashTrack _pickVideo(List<_DashTrack> tracks, String? quality) {
  final int? wanted = _heightOf(quality);
  _DashTrack best = tracks.first;
  int bestScore = -1 << 30;
  for (final _DashTrack track in tracks) {
    final int height = track.height ?? 0;
    int score;
    if (wanted == null) {
      score = height * 1000 + track.bandwidth ~/ 1000;
    } else if (height <= 0) {
      score = -100000;
    } else {
      final int delta = (height - wanted).abs();
      // Prefer the requested height, then the next-smaller track, then the
      // higher bitrate. A lower resolution downloads faster and still plays.
      score = -delta * 1000;
      if (height <= wanted) score += 100;
      score += track.bandwidth ~/ 1000;
    }
    if (score > bestScore) {
      bestScore = score;
      best = track;
    }
  }
  return best;
}

_DashTrack _pickAudio(List<_DashTrack> tracks, String? audio) {
  final String? wanted = _normalizeLanguage(audio);
  if (wanted != null) {
    for (final _DashTrack track in tracks) {
      if (_normalizeLanguage(track.lang) == wanted) return track;
    }
  }
  // No language match (or "Auto"/"Original"): the highest bitrate audio.
  return tracks.reduce(
    (_DashTrack a, _DashTrack b) => a.bandwidth >= b.bandwidth ? a : b,
  );
}

int? _heightOf(String? value) {
  if (value == null) return null;
  if (value.toLowerCase() == 'auto') return null;
  final RegExpMatch? match = RegExp(r'(\d{3,4})').firstMatch(value);
  return int.tryParse(match?.group(1) ?? '');
}

String? _normalizeLanguage(String? raw) {
  final String? value = raw?.toLowerCase().trim();
  if (value == null || value.isEmpty) return null;
  if (value == 'auto' || value == 'original' || value == 'all') return null;
  const Map<String, String> aliases = <String, String>{
    'en': 'english',
    'eng': 'english',
    'hi': 'hindi',
    'hin': 'hindi',
    'ta': 'tamil',
    'tam': 'tamil',
    'te': 'telugu',
    'tel': 'telugu',
    'ml': 'malayalam',
    'mal': 'malayalam',
    'kn': 'kannada',
    'kan': 'kannada',
    'bn': 'bengali',
    'ben': 'bengali',
    'mr': 'marathi',
    'mar': 'marathi',
    'pa': 'punjabi',
    'pan': 'punjabi',
    'gu': 'gujarati',
    'guj': 'gujarati',
    'ur': 'urdu',
    'urd': 'urdu',
    'ja': 'japanese',
    'jpn': 'japanese',
    'ko': 'korean',
    'kor': 'korean',
    'zh': 'chinese',
    'zho': 'chinese',
    'chi': 'chinese',
    'es': 'spanish',
    'spa': 'spanish',
    'pt': 'portuguese',
    'por': 'portuguese',
    'fr': 'french',
    'fra': 'french',
    'fre': 'french',
    'de': 'german',
    'deu': 'german',
    'ger': 'german',
    'it': 'italian',
    'ita': 'italian',
    'ar': 'arabic',
    'ara': 'arabic',
    'ru': 'russian',
    'rus': 'russian',
    'tr': 'turkish',
    'tur': 'turkish',
    'id': 'indonesian',
    'ind': 'indonesian',
    'th': 'thai',
    'tha': 'thai',
    'vi': 'vietnamese',
    'vie': 'vietnamese',
    'ms': 'malay',
    'msa': 'malay',
    'may': 'malay',
  };
  return aliases[value] ?? value;
}

String _buildLocalManifest({
  required _DashTrack video,
  required _DashTrack audio,
  required Duration? duration,
  required List<DashResource> resources,
}) {
  final XmlBuilder builder = XmlBuilder();
  builder.processing('xml', 'version="1.0" encoding="utf-8"');
  builder.element(
    'MPD',
    attributes: <String, String>{
      'xmlns': 'urn:mpeg:dash:schema:mpd:2011',
      'profiles': 'urn:mpeg:dash:profile:isoff-live:2011',
      'type': 'static',
      'minBufferTime': 'PT2S',
      if (duration != null)
        'mediaPresentationDuration': _formatDuration(duration),
    },
    nest: () {
      builder.element(
        'Period',
        nest: () {
          _writeTrack(builder, video, 'v', resources);
          _writeTrack(builder, audio, 'a', resources);
        },
      );
    },
  );
  return builder.buildDocument().toXmlString(pretty: false);
}

void _writeTrack(
  XmlBuilder builder,
  _DashTrack track,
  String prefix,
  List<DashResource> resources,
) {
  final String initPath = '$prefix/init.m4s';
  final String mediaPath = '$prefix/\$Number%05d\$.m4s';
  resources.add(DashResource(url: track.initUrl, relativePath: initPath));
  for (int index = 0; index < track.segments.length; index++) {
    resources.add(
      DashResource(
        url: track.segments[index].url,
        relativePath: '$prefix/${(index + 1).toString().padLeft(5, '0')}.m4s',
      ),
    );
  }
  builder.element(
    'AdaptationSet',
    attributes: <String, String>{
      'contentType': track.kind,
      'mimeType': track.mimeType,
      'segmentAlignment': 'true',
      'startWithSAP': '1',
      if (track.lang != null && track.lang!.trim().isNotEmpty)
        'lang': track.lang!.trim(),
    },
    nest: () {
      builder.element(
        'Representation',
        attributes: <String, String>{
          'id': track.kind,
          'bandwidth': '${track.bandwidth}',
          if (track.width != null) 'width': '${track.width}',
          if (track.height != null) 'height': '${track.height}',
          if (track.codecs != null && track.codecs!.isNotEmpty)
            'codecs': track.codecs!,
          if (track.samplingRate != null)
            'audioSamplingRate': track.samplingRate!,
        },
        nest: () {
          final Map<String, String>? channel = track.channelAttributes;
          if (channel != null) {
            builder.element('AudioChannelConfiguration', attributes: channel);
          }
          builder.element(
            'SegmentTemplate',
            attributes: <String, String>{
              'timescale': '${track.template.timescale}',
              'initialization': initPath,
              'media': mediaPath,
              'startNumber': '1',
            },
            nest: () {
              builder.element(
                'SegmentTimeline',
                nest: () {
                  for (final _DashSegment segment in track.segments) {
                    builder.element(
                      'S',
                      attributes: <String, String>{
                        't': '${segment.time}',
                        'd': '${segment.duration}',
                      },
                    );
                  }
                },
              );
            },
          );
        },
      );
    },
  );
}

int _trackDurationMs(_DashTrack track) {
  final int ticks = track.segments.fold(
    0,
    (int sum, _DashSegment segment) => sum + segment.duration,
  );
  if (ticks <= 0 || track.template.timescale <= 0) return 0;
  return (ticks * 1000 / track.template.timescale).round();
}

String _formatDuration(Duration duration) {
  final int milliseconds = duration.inMilliseconds;
  final int seconds = milliseconds ~/ 1000;
  final int millis = milliseconds % 1000;
  if (millis == 0) return 'PT${seconds}S';
  return 'PT$seconds.${millis.toString().padLeft(3, '0')}S';
}

List<_DashSegment> _expandSegments(
  _DashTemplate template, {
  required String id,
  required int bandwidth,
  required Duration? periodDuration,
}) {
  final String media = template.media;
  if (media.isEmpty) {
    throw const DashUnsupported('The DASH template has no media address.');
  }
  final List<_DashSegment> segments = <_DashSegment>[];
  final int startNumber = template.startNumber;
  final XmlElement? timeline = template.timeline;
  if (timeline != null) {
    int number = startNumber;
    int? time;
    for (final XmlElement chunk in _kids(timeline, 'S')) {
      final int? explicitTime = int.tryParse(_attr(chunk, 't') ?? '');
      if (explicitTime != null) time = explicitTime;
      final int? duration = int.tryParse(_attr(chunk, 'd') ?? '');
      if (time == null || duration == null || duration <= 0) {
        throw const DashUnsupported(
          'The DASH timeline is missing segment timing.',
        );
      }
      int repeat = int.tryParse(_attr(chunk, 'r') ?? '0') ?? 0;
      if (repeat < 0) {
        if (periodDuration == null) {
          throw const DashUnsupported(
            'The DASH timeline is open-ended and cannot be saved.',
          );
        }
        final int periodTicks =
            (periodDuration.inMilliseconds * template.timescale / 1000).round();
        final int remaining = periodTicks - time;
        repeat = math.max(0, (remaining / duration).ceil() - 1);
      }
      for (int index = 0; index <= repeat; index++) {
        final int segmentTime = time!;
        segments.add(
          _DashSegment(
            time: segmentTime,
            duration: duration,
            url: _segmentUri(
              template.base,
              media,
              id,
              bandwidth,
              number,
              segmentTime,
            ),
          ),
        );
        number++;
        time = segmentTime + duration;
      }
    }
    return segments;
  }

  final int? duration = int.tryParse(template.duration);
  if (duration == null || duration <= 0 || periodDuration == null) {
    throw const DashUnsupported(
      'This DASH manifest uses an unsupported segment layout.',
    );
  }
  final int total =
      (periodDuration.inMilliseconds * template.timescale / 1000 / duration)
          .ceil();
  int time = 0;
  for (int index = 0; index < total; index++) {
    final int number = startNumber + index;
    segments.add(
      _DashSegment(
        time: time,
        duration: duration,
        url: _segmentUri(template.base, media, id, bandwidth, number, time),
      ),
    );
    time += duration;
  }
  return segments;
}

Uri _segmentUri(
  Uri base,
  String media,
  String id,
  int bandwidth,
  int number,
  int time,
) {
  final String expanded = _expandTemplate(
    media,
    representationId: id,
    bandwidth: bandwidth,
    number: number,
    time: time,
  );
  return base.resolve(expanded);
}

String _expandTemplate(
  String template, {
  required String representationId,
  required int bandwidth,
  required int number,
  required int time,
}) {
  final StringBuffer out = StringBuffer();
  int index = 0;
  while (index < template.length) {
    final int dollar = template.indexOf(r'$', index);
    if (dollar < 0) {
      out.write(template.substring(index));
      break;
    }
    out.write(template.substring(index, dollar));
    final int end = template.indexOf(r'$', dollar + 1);
    if (end < 0) {
      out.write(template.substring(dollar));
      break;
    }
    final String token = template.substring(dollar + 1, end);
    if (token.isEmpty) {
      out.write(r'$');
      index = end + 1;
      continue;
    }
    final RegExpMatch? match =
        RegExp(r'^([A-Za-z]+)(?:%0(\d+)d)?$').firstMatch(token);
    if (match == null) {
      out.write(template.substring(dollar, end + 1));
      index = end + 1;
      continue;
    }
    final String name = match.group(1)!;
    final int? width = int.tryParse(match.group(2) ?? '');
    String value;
    switch (name) {
      case 'RepresentationID':
        value = representationId;
        break;
      case 'Bandwidth':
        value = '$bandwidth';
        break;
      case 'Number':
        value = '$number';
        break;
      case 'Time':
        value = '$time';
        break;
      default:
        value = '';
    }
    if (width != null && value.isNotEmpty) {
      value = value.padLeft(width, '0');
    }
    out.write(value);
    index = end + 1;
  }
  return out.toString();
}

class _DashSegment {
  const _DashSegment({
    required this.time,
    required this.duration,
    required this.url,
  });

  final int time;
  final int duration;
  final Uri url;
}

class _DashTrack {
  const _DashTrack({
    required this.kind,
    required this.initUrl,
    required this.bandwidth,
    required this.width,
    required this.height,
    required this.codecs,
    required this.mimeType,
    required this.lang,
    required this.samplingRate,
    required this.channelAttributes,
    required this.template,
    required this.segments,
  });

  final String kind;
  final Uri initUrl;
  final int bandwidth;
  final int? width;
  final int? height;
  final String? codecs;
  final String mimeType;
  final String? lang;
  final String? samplingRate;
  final Map<String, String>? channelAttributes;
  final _DashTemplate template;
  final List<_DashSegment> segments;
}

class _DashTemplate {
  const _DashTemplate({
    required this.base,
    required this.media,
    required this.initialization,
    required this.timescale,
    required this.startNumber,
    required this.duration,
    required this.timeline,
  });

  final Uri base;
  final String media;
  final String initialization;
  final int timescale;
  final int startNumber;
  final String duration;
  final XmlElement? timeline;
}

_DashTemplate? _templateFor(
  XmlElement adaptation,
  XmlElement representation,
  Uri base,
) {
  final XmlElement? adaptationTemplate = _kid(adaptation, 'SegmentTemplate');
  final XmlElement? representationTemplate =
      _kid(representation, 'SegmentTemplate');
  if (adaptationTemplate == null && representationTemplate == null) {
    return null;
  }
  final Map<String, String> attributes = <String, String>{};
  XmlElement? timeline;
  for (final XmlElement? element in <XmlElement?>[
    adaptationTemplate,
    representationTemplate,
  ]) {
    if (element == null) continue;
    attributes.addAll(_attributes(element));
    final XmlElement? found = _kid(element, 'SegmentTimeline');
    if (found != null) timeline = found;
  }
  final String media = attributes['media'] ?? '';
  final String initialization = attributes['initialization'] ?? '';
  if (media.isEmpty || initialization.isEmpty) return null;
  final XmlElement templateElement =
      representationTemplate ?? adaptationTemplate!;
  return _DashTemplate(
    base: _resolveBase(base, templateElement),
    media: media,
    initialization: initialization,
    timescale: int.tryParse(attributes['timescale'] ?? '1') ?? 1,
    startNumber: int.tryParse(attributes['startNumber'] ?? '1') ?? 1,
    duration: attributes['duration'] ?? '',
    timeline: timeline,
  );
}

String _kindOf(XmlElement adaptation) {
  final String explicit =
      (_attr(adaptation, 'contentType') ?? '').toLowerCase();
  if (explicit.isNotEmpty) return explicit;
  final String mime = (_attr(adaptation, 'mimeType') ?? '').toLowerCase();
  if (mime.startsWith('video/')) return 'video';
  if (mime.startsWith('audio/')) return 'audio';
  for (final XmlElement representation in _kids(adaptation, 'Representation')) {
    final String value =
        (_attr(representation, 'mimeType') ?? '').toLowerCase();
    if (value.startsWith('video/')) return 'video';
    if (value.startsWith('audio/')) return 'audio';
  }
  return '';
}

bool _hasContentProtection(XmlElement element) {
  return _kids(element, 'ContentProtection').isNotEmpty;
}

Uri _resolveBase(Uri current, XmlElement element) {
  final XmlElement? base = _kid(element, 'BaseURL');
  final String value = base?.innerText.trim() ?? '';
  if (value.isEmpty) return current;
  try {
    return current.resolve(value);
  } on FormatException {
    return current;
  }
}

Duration? _parseDuration(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final RegExpMatch? match = RegExp(
    r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
  ).firstMatch(raw.trim());
  if (match == null) return null;
  final int days = int.tryParse(match.group(1) ?? '') ?? 0;
  final int hours = int.tryParse(match.group(2) ?? '') ?? 0;
  final int minutes = int.tryParse(match.group(3) ?? '') ?? 0;
  final double seconds = double.tryParse(match.group(4) ?? '') ?? 0;
  return Duration(
    milliseconds: (((days * 24 + hours) * 60 + minutes) * 60 * 1000) +
        (seconds * 1000).round(),
  );
}

Map<String, String> _attributes(XmlElement element) {
  return <String, String>{
    for (final XmlAttribute attribute in element.attributes)
      attribute.name.local: attribute.value,
  };
}

String? _attr(XmlElement element, String name) {
  for (final XmlAttribute attribute in element.attributes) {
    if (attribute.name.local == name) return attribute.value;
  }
  return null;
}

List<XmlElement> _kids(XmlElement element, String name) {
  return element.childElements
      .where((XmlElement child) => child.name.local == name)
      .toList(growable: false);
}

XmlElement? _kid(XmlElement element, String name) {
  for (final XmlElement child in element.childElements) {
    if (child.name.local == name) return child;
  }
  return null;
}
