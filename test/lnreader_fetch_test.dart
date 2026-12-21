import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/sources/lnreader_host.dart';

/// Local HTTP server standing in for a Cloudflare-protected novel site that
/// rejects browser-like clients (Dart's TLS stack + Chrome UA) but answers a
/// plain Dart client normally, as novelfull.com does.
Future<HttpServer> _startChallengeServer({
  required List<Map<String, String>> seenHeaders,
  required List<String> seenMethods,
  required List<String> seenBodies,
  bool challenge = true,
}) async {
  final HttpServer server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    0,
  );
  server.listen((HttpRequest request) async {
    final Map<String, String> headers = <String, String>{};
    request.headers.forEach((String name, List<String> values) {
      headers[name.toLowerCase()] = values.join(', ');
    });
    seenHeaders.add(headers);
    seenMethods.add(request.method);
    seenBodies.add(await utf8.decoder.bind(request).join());
    final String ua = headers['user-agent'] ?? '';
    final bool browserLike =
        ua.contains('Chrome') || headers.containsKey('sec-fetch-mode');
    if (challenge && browserLike) {
      request.response.statusCode = HttpStatus.forbidden;
      request.response.headers.contentType = ContentType.html;
      request.response.write(
        '<!DOCTYPE html><html><head><title>Just a moment...</title>'
        '<script src="/cdn-cgi/challenge-platform/x.js"></script>'
        '</head><body>Enable JavaScript and cookies to continue</body></html>',
      );
    } else {
      request.response.statusCode = HttpStatus.ok;
      request.response.headers.contentType = ContentType.html;
      request.response.write('<html><body>novel list</body></html>');
    }
    await request.response.close();
  });
  return server;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('retries a Cloudflare challenge with plain headers and keeps plugin '
      'headers', () async {
    final List<Map<String, String>> seen = <Map<String, String>>[];
    final List<String> methods = <String>[];
    final List<String> bodies = <String>[];
    final HttpServer server = await _startChallengeServer(
      seenHeaders: seen,
      seenMethods: methods,
      seenBodies: bodies,
    );
    addTearDown(() => server.close(force: true));
    final LnReaderHttpResponse response = await LnReaderHost.instance
        .debugFetch(
          'http://127.0.0.1:${server.port}/search?keyword=shadow%20slave',
          <Object?, Object?>{
            'headers': <String, String>{'X-Plugin-Token': 'abc'},
          },
        );
    expect(response.status, 200);
    expect(response.body, contains('novel list'));
    expect(seen, hasLength(2));
    expect(seen.first['user-agent'], contains('Chrome'));
    expect(seen.first['x-plugin-token'], 'abc');
    expect(seen.last['user-agent'] ?? '', isNot(contains('Chrome')));
    expect(seen.last.containsKey('sec-fetch-mode'), isFalse);
    expect(seen.last['x-plugin-token'], 'abc');
  });

  test('does not retry an ordinary 403 response', () async {
    final List<Map<String, String>> seen = <Map<String, String>>[];
    final List<String> methods = <String>[];
    final List<String> bodies = <String>[];
    final HttpServer server = await _startChallengeServer(
      seenHeaders: seen,
      seenMethods: methods,
      seenBodies: bodies,
      challenge: false,
    );
    addTearDown(() => server.close(force: true));
    // The plain branch returns 200, so use a dedicated server that answers 403
    // without any challenge markers.
    final HttpServer forbidden = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => forbidden.close(force: true));
    int requests = 0;
    forbidden.listen((HttpRequest request) async {
      requests++;
      request.response.statusCode = HttpStatus.forbidden;
      request.response.write('Forbidden by policy');
      await request.response.close();
    });
    final LnReaderHttpResponse response = await LnReaderHost.instance
        .debugFetch(
          'http://127.0.0.1:${forbidden.port}/private',
          <Object?, Object?>{},
        );
    expect(response.status, 403);
    expect(response.body, 'Forbidden by policy');
    expect(requests, 1);
  });

  test('retries a POST challenge with the same method and body', () async {
    final List<Map<String, String>> seen = <Map<String, String>>[];
    final List<String> methods = <String>[];
    final List<String> bodies = <String>[];
    final HttpServer server = await _startChallengeServer(
      seenHeaders: seen,
      seenMethods: methods,
      seenBodies: bodies,
    );
    addTearDown(() => server.close(force: true));
    final LnReaderHttpResponse response = await LnReaderHost.instance
        .debugFetch(
          'http://127.0.0.1:${server.port}/search',
          <Object?, Object?>{
            'method': 'POST',
            'headers': <String, String>{
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            'body': 'keyword=shadow+slave&page=1',
          },
        );
    expect(response.status, 200);
    expect(methods, <String>['POST', 'POST']);
    expect(bodies, <String>[
      'keyword=shadow+slave&page=1',
      'keyword=shadow+slave&page=1',
    ]);
    expect(seen.last['content-type'], contains('application/x-www-form-urlencoded'));
  });
}
