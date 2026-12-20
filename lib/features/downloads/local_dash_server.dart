import 'dart:async';
import 'dart:io';
import 'dart:math';

/// Serves one downloaded DASH folder to ExoPlayer over loopback.
///
/// ExoPlayer's DASH source is only wired to the HTTP data source in
/// `video_player`, so a `file://` manifest cannot be opened directly. A tiny
/// in-process server keeps the offline folder local while giving the player a
/// normal loopback URL. Nothing leaves the device.
class LocalDashServer {
  LocalDashServer._();

  static final LocalDashServer instance = LocalDashServer._();

  HttpServer? _server;
  StreamSubscription<HttpRequest>? _subscription;
  final Map<String, Directory> _roots = <String, Directory>{};

  /// Registers [manifestPath] and returns the loopback URL to play.
  Future<String> serve(String manifestPath) async {
    final File manifest = File(manifestPath);
    if (!await manifest.exists()) {
      throw StateError('The offline DASH manifest is missing.');
    }
    final HttpServer server = await _ensureServer();
    final String token = _token();
    _roots[token] = manifest.parent;
    final String name = manifest.uri.pathSegments.last;
    return 'http://${server.address.address}:${server.port}/$token/$name';
  }

  /// Stops the loopback server (used by tests and shutdown).
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    await _server?.close(force: true);
    _server = null;
    _roots.clear();
  }

  Future<HttpServer> _ensureServer() async {
    final HttpServer? existing = _server;
    if (existing != null) return existing;
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    _server = server;
    _subscription = server.listen(_handle);
    return server;
  }

  String _token() {
    final Random random = Random.secure();
    return List<String>.generate(
      16,
      (int _) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _handle(HttpRequest request) async {
    final HttpResponse response = request.response;
    try {
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        await response.close();
        return;
      }
      final List<String> segments = request.uri.pathSegments;
      if (segments.length < 2) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      final Directory? root = _roots[segments.first];
      if (root == null) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      final List<String> relative = segments.sublist(1);
      if (relative
          .any((String part) => part.isEmpty || part == '.' || part == '..')) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      final File file = File(
        '${root.path}${Platform.pathSeparator}'
        '${relative.join(Platform.pathSeparator)}',
      );
      final String rootPath = root.absolute.path;
      final String filePath = file.absolute.path;
      if (!filePath.startsWith('$rootPath${Platform.pathSeparator}') ||
          !await file.exists()) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      final int length = await file.length();
      final String? range = request.headers.value(HttpHeaders.rangeHeader);
      int start = 0;
      int end = length > 0 ? length - 1 : 0;
      bool partial = false;
      if (range != null) {
        final RegExpMatch? match =
            RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(range.trim());
        if (match != null) {
          final String first = match.group(1) ?? '';
          final String last = match.group(2) ?? '';
          if (first.isEmpty) {
            final int suffix = int.tryParse(last) ?? 0;
            start = max(0, length - suffix);
          } else {
            start = int.tryParse(first) ?? 0;
            if (last.isNotEmpty) end = int.tryParse(last) ?? end;
          }
          if (length == 0 || start < 0 || start >= length) {
            response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
            response.headers.set(
              HttpHeaders.contentRangeHeader,
              'bytes */$length',
            );
            await response.close();
            return;
          }
          end = min(end, length - 1);
          partial = true;
        }
      }
      final int contentLength = length == 0 ? 0 : end - start + 1;
      response.statusCode = partial ? HttpStatus.partialContent : HttpStatus.ok;
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      response.headers.contentType =
          ContentType.parse(_contentType(relative, filePath));
      response.contentLength = contentLength;
      if (partial) {
        response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$end/$length',
        );
      }
      if (request.method == 'HEAD' || contentLength == 0) {
        await response.close();
        return;
      }
      await response.addStream(file.openRead(start, end + 1));
      await response.close();
    } catch (_) {
      try {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
      } catch (_) {
        // The socket may already be gone.
      }
    }
  }

  String _contentType(List<String> relative, String path) {
    final String extension = path.split('.').last.toLowerCase();
    switch (extension) {
      case 'mpd':
        return 'application/dash+xml';
      case 'm4s':
      case 'mp4':
      case 'm4v':
        return relative.first == 'a' ? 'audio/mp4' : 'video/mp4';
      case 'ts':
        return 'video/mp2t';
      case 'aac':
        return 'audio/aac';
      case 'webm':
        return 'video/webm';
      default:
        return 'application/octet-stream';
    }
  }
}
