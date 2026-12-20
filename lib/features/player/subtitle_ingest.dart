import 'dart:convert';
import 'dart:io';

import 'downloaded_subtitle_store.dart';
import 'playback_source.dart';

/// Stable storage key shared by streaming playback and offline downloads.
///
/// The player and the download sheet both strip the episode suffix from the
/// display title before calling this, so a subtitle cached while downloading
/// is listed again when that episode is reopened offline.
String subtitleContentKey(String title, int? episode) {
  final String base = title.trim().isEmpty ? 'local' : title.trim();
  return '${base.toLowerCase()}|${episode ?? 0}';
}

/// True for `English`, `English SDH`, `en`, `en-US` and similar labels.
bool isEnglishSubtitle(String? raw) {
  final String value = (raw ?? '').trim().toLowerCase();
  if (value.isEmpty) return false;
  if (value == 'en' || value == 'eng' || value == 'english') return true;
  if (value.startsWith('en-') ||
      value.startsWith('en_') ||
      value.startsWith('en ')) {
    return true;
  }
  return RegExp(r'\benglish\b').hasMatch(value);
}

/// Fetches one provider subtitle, returning only a usable SRT/VTT body.
Future<String?> fetchSubtitleFile(
  String url, {
  Map<String, String> headers = const <String, String>{},
}) async {
  final Uri? uri = Uri.tryParse(url.trim());
  if (uri == null || !uri.hasScheme) return null;
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);
  try {
    final HttpClientRequest request = await client.getUrl(uri);
    headers.forEach(request.headers.set);
    final HttpClientResponse response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    final String raw = await response
        .transform(const Utf8Decoder(allowMalformed: true))
        .join();
    if (!raw.contains('-->')) return null;
    return raw;
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Keeps every subtitle the source returned, even before the viewer taps one.
/// Dedupe by label (not URL) because provider CDN links carry expiring tokens.
Future<void> cacheProviderSubtitles({
  required List<PlaybackSubtitle> subtitles,
  required String contentKey,
  Map<String, String> headers = const <String, String>{},
  DownloadedSubtitleStore? store,
}) async {
  if (subtitles.isEmpty) return;
  final DownloadedSubtitleStore target = store ?? DownloadedSubtitleStore();

  // Fetch in parallel, save one by one: the JSON index is read-modify-write,
  // so concurrent saves would overwrite each other and lose tracks.
  final List<String?> texts = await Future.wait<String?>(<Future<String?>>[
    for (final PlaybackSubtitle subtitle in subtitles)
      fetchSubtitleFile(subtitle.url, headers: headers),
  ]);
  for (int index = 0; index < subtitles.length; index++) {
    final String? text = texts[index];
    if (text == null) continue;
    final PlaybackSubtitle subtitle = subtitles[index];
    await target.save(
      contentKey: contentKey,
      label: 'Provider · ${subtitle.label}',
      language: subtitle.lang ?? '',
      text: text,
      dedupeKey: 'provider:${subtitle.label.toLowerCase()}',
      source: 'provider',
    );
  }
}
