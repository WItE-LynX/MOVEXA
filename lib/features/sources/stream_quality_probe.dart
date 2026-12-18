import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'extension_host.dart';

/// Reads the real video height out of a DASH manifest or HLS master playlist.
///
/// MovieBox labels every mirror of an episode with one shared "highest"
/// quality, so a chip that says 1080p can point at a 480p manifest. The player
/// and the download picker both rank mirrors by that label, which made a 480p
/// stream look like a broken 1080p one. This probe inspects the manifest the
/// mirror actually serves and rewrites the label with the height it contains.
///
/// The probe is deliberately best-effort: a timeout, an HTTP error or an
/// unparseable manifest keeps the extension's original label. It never invents
/// a height and never upscales anything.
class StreamQualityProbe {
  const StreamQualityProbe._();

  /// Manifests are small; a few hundred KB is plenty for a Representation
  /// list. The cap keeps a hostile endpoint from buffering unbounded data.
  static const int maxBytes = 512 * 1024;

  /// Default per-link budget. Playback waits for the label, so a dead mirror
  /// must not hold the spinner for long.
  static const Duration defaultTimeout = Duration(seconds: 2);

  /// Largest video height declared in a DASH manifest. Audio-only
  /// representations (and subtitle tracks) are ignored.
  static int? dashHeight(String manifest) {
    int? best;
    for (final RegExpMatch match
        in RegExp(r'<Representation\b[^>]*>').allMatches(manifest)) {
      final String tag = match.group(0)!;
      final String lower = tag.toLowerCase();
      if (lower.contains('mimetype="audio') ||
          lower.contains('mimetype="text') ||
          lower.contains('contenttype="audio')) {
        continue;
      }
      final RegExpMatch? height =
          RegExp(r'height\s*=\s*"(\d{2,4})"').firstMatch(tag);
      if (height == null) continue;
      final int? value = int.tryParse(height.group(1)!);
      if (value == null || value < 144) continue;
      if (best == null || value > best) best = value;
    }
    return best;
  }

  /// Largest `RESOLUTION=WxH` height in an HLS master playlist. A media
  /// playlist (one variant, no `#EXT-X-STREAM-INF`) returns null because it
  /// carries no resolution at all.
  static int? hlsHeight(String playlist) {
    if (!playlist.contains('#EXT-X-STREAM-INF')) return null;
    int? best;
    for (final RegExpMatch match
        in RegExp(r'RESOLUTION=\d+x(\d{2,4})', caseSensitive: false)
            .allMatches(playlist)) {
      final int? value = int.tryParse(match.group(1)!);
      if (value == null || value < 144) continue;
      if (best == null || value > best) best = value;
    }
    return best;
  }

  /// True when the label or the address is worth a manifest round-trip.
  ///
  /// A 480p label on a non-DASH/HLS address is already plausible; probing
  /// every mirror would slow down ordinary playback for no gain.
  static bool needsProbe(ExtensionLink link) {
    final String url = link.url.toLowerCase();
    final bool dash = link.isDash || url.contains('.mpd');
    final bool hls = link.isM3u8 ||
        url.contains('.m3u8') ||
        (link.type ?? '').toLowerCase().contains('hls');
    if (!dash && !hls) return false;
    final int? label = _heightOf(link.quality);
    if (label != null && label >= 720) return true;
    // `.../low/480p/...`-style paths are a strong hint that a high label is
    // wrong even when the label itself is missing.
    return RegExp(r'/(\d{3,4})p/').hasMatch(url);
  }

  /// Rewrites [links] with the height their manifests really contain.
  ///
  /// [loader] is injectable so tests never touch the network.
  static Future<List<ExtensionLink>> relabel(
    List<ExtensionLink> links, {
    Duration timeout = defaultTimeout,
    ManifestLoader? loader,
  }) {
    final ManifestLoader fetch = loader ?? _fetch;
    return Future.wait(<Future<ExtensionLink>>[
      for (final ExtensionLink link in links)
        if (!needsProbe(link))
          Future<ExtensionLink>.value(link)
        else
          _relabelOne(link, timeout, fetch),
    ]);
  }

  static Future<ExtensionLink> _relabelOne(
    ExtensionLink link,
    Duration timeout,
    ManifestLoader fetch,
  ) async {
    final String? manifest = await fetch(link, timeout);
    if (manifest == null) return link;
    final String url = link.url.toLowerCase();
    final bool dash = link.isDash || url.contains('.mpd');
    final int? height = dash ? dashHeight(manifest) : hlsHeight(manifest);
    if (height == null) return link;
    final String label = '${height}p';
    if (link.quality == label) return link;
    if (kDebugMode || kProfileMode) {
      debugPrint(
        'MOVEXA_QUALITY real=$label was=${link.quality ?? '?'} '
        'url=${link.url}',
      );
    }
    return link.copyWith(quality: label);
  }

  static Future<String?> _fetch(
    ExtensionLink link,
    Duration timeout,
  ) async {
    final Uri? uri = Uri.tryParse(link.url);
    if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) {
      return null;
    }
    final HttpClient client = HttpClient()
      ..connectionTimeout = timeout
      ..idleTimeout = timeout;
    try {
      final HttpClientRequest request =
          await client.getUrl(uri).timeout(timeout);
      if (link.referer != null && link.referer!.isNotEmpty) {
        request.headers.set(HttpHeaders.refererHeader, link.referer!);
      }
      for (final MapEntry<String, String> header in link.headers.entries) {
        request.headers.set(header.key, header.value);
      }
      if (request.headers.value(HttpHeaders.userAgentHeader) == null) {
        request.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Linux; Android 12) AppleWebKit/537.36',
        );
      }
      final HttpClientResponse response =
          await request.close().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>();
        return null;
      }
      final List<int> bytes = <int>[];
      await for (final List<int> chunk in response.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length >= maxBytes) break;
      }
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static int? _heightOf(String? quality) {
    if (quality == null) return null;
    final RegExpMatch? match = RegExp(r'(\d{3,4})').firstMatch(quality);
    final int? height = int.tryParse(match?.group(1) ?? '');
    return height != null && height >= 144 ? height : null;
  }
}

/// Fetches one manifest body, or null when it cannot be read in time.
typedef ManifestLoader = Future<String?> Function(
  ExtensionLink link,
  Duration timeout,
);
