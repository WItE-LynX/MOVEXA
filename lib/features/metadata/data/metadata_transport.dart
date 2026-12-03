import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/network/network_allowlist.dart';

class MetadataResponse {
  const MetadataResponse({
    required this.statusCode,
    required this.body,
    this.headers = const <String, String>{},
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;

  Map<String, dynamic> get json {
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected a JSON object');
    }
    return decoded;
  }
}

class MetadataNetworkException implements Exception {
  const MetadataNetworkException(
    this.message, {
    this.statusCode,
    this.retryAfter,
  });

  final String message;
  final int? statusCode;
  final Duration? retryAfter;

  @override
  String toString() => 'MetadataNetworkException($statusCode): $message';
}

/// One seam for every HTTP request. Tests inject a fake; production uses
/// [IoMetadataTransport]. The allowlist is enforced here, before a socket is
/// opened, so no other layer can reach another host.
abstract class MetadataTransport {
  Future<MetadataResponse> post(Uri uri, String body);
}

class IoMetadataTransport implements MetadataTransport {
  IoMetadataTransport({HttpClient? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? HttpClient();

  final HttpClient _client;
  final Duration timeout;

  @override
  Future<MetadataResponse> post(Uri uri, String body) async {
    if (!NetworkAllowlist.isAllowed(uri) ||
        !NetworkAllowlist.isAniListGraphQl(uri)) {
      throw MetadataNetworkException('Host is not allowlisted: ${uri.host}');
    }
    final HttpClientRequest request = await _client
        .postUrl(uri)
        .timeout(timeout);
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.userAgentHeader, 'MOVEXA/0.1 metadata');
    request.write(body);
    final HttpClientResponse response = await request.close().timeout(timeout);
    final String text = await utf8.decoder.bind(response).join().timeout(timeout);
    final Map<String, String> headers = <String, String>{};
    response.headers.forEach((String name, List<String> values) {
      if (values.isNotEmpty) headers[name.toLowerCase()] = values.first;
    });
    if (response.statusCode >= 400) {
      final int? retrySeconds =
          int.tryParse(headers['retry-after'] ?? '');
      throw MetadataNetworkException(
        'AniList returned ${response.statusCode}',
        statusCode: response.statusCode,
        retryAfter: retrySeconds == null
            ? null
            : Duration(seconds: retrySeconds.clamp(1, 60)),
      );
    }
    return MetadataResponse(
      statusCode: response.statusCode,
      body: text,
      headers: headers,
    );
  }
}
