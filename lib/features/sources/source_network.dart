import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A source entry read from a remote repository manifest.
///
/// The repository's extension URL and checksum are recorded, but nothing is
/// downloaded or executed until the user installs that source.
class RemoteSourceDraft {
  const RemoteSourceDraft({
    required this.name,
    required this.language,
    required this.version,
    this.description,
    this.domain,
    this.iconUrl,
    this.pluginUrl,
    this.fileHash,
    this.internalName,
    this.nsfw = false,
  });

  final String name;
  final String language;
  final String version;
  final String? description;
  final String? domain;
  final String? iconUrl;

  /// Direct extension binary listed by the repository (for CloudStream this
  /// is the `.cs3` URL). Null for manifest-only repositories.
  final String? pluginUrl;

  /// Optional `sha256-...` checksum published by the repository.
  final String? fileHash;
  final String? internalName;
  final bool nsfw;
}

/// Repository name plus every source its manifest lists.
class RemoteRepoDraft {
  const RemoteRepoDraft({
    required this.name,
    required this.author,
    required this.sources,
  });

  final String name;
  final String author;
  final List<RemoteSourceDraft> sources;
}

/// A user-facing failure while reading a repository manifest.
class RemoteRepoException implements Exception {
  const RemoteRepoException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef RemoteRepoLoader = Future<RemoteRepoDraft> Function(String url);

/// Swappable entry point so widget tests never touch the network.
class SourceRepoFetcher {
  SourceRepoFetcher._();

  static RemoteRepoLoader loader = fetchRemoteRepo;

  static Future<RemoteRepoDraft> load(String url) => loader(url);
}

/// Fetches a repository manifest and its plugin list(s).
///
/// Supported shapes:
/// * CloudStream `repo.json` with `pluginLists` (or an inline `plugins` list).
/// * A bare plugin/source array such as Aniyomi/Mihon `index.min.json`.
/// * A Stremio addon manifest.
Future<RemoteRepoDraft> fetchRemoteRepo(String url) async {
  final Uri uri = _validatedUri(url);
  final Object? decoded = _decode(await _get(uri), uri);
  return _repoFromPayload(uri, decoded);
}

Future<RemoteRepoDraft> _repoFromPayload(Uri uri, Object? decoded) async {
  if (decoded is List) {
    return buildRemoteRepoFromPlugins(uri, decoded);
  }
  if (decoded is Map<String, dynamic>) {
    if (_looksLikeStremioManifest(decoded)) {
      return buildRemoteRepoFromStremio(uri, decoded);
    }
    final Object? lists = decoded['pluginLists'];
    if (lists is List && lists.isNotEmpty) {
      final List<Object?> items = <Object?>[];
      for (final Object? listUrl in lists.take(5)) {
        if (listUrl is! String || listUrl.trim().isEmpty) continue;
        final Uri pluginUri = _validatedUri(listUrl);
        final Object? pluginPayload = _decode(await _get(pluginUri), pluginUri);
        if (pluginPayload is List) items.addAll(pluginPayload);
      }
      if (items.isEmpty) {
        throw const RemoteRepoException(
          'The repository did not return any sources.',
        );
      }
      return buildRemoteRepoFromPlugins(
        uri,
        items,
        name: _text(decoded['name']),
      );
    }
    final Object? inlinePlugins = decoded['plugins'];
    if (inlinePlugins is List) {
      return buildRemoteRepoFromPlugins(
        uri,
        inlinePlugins,
        name: _text(decoded['name']),
      );
    }
  }
  throw const RemoteRepoException(
    'This URL does not contain a supported repository manifest.',
  );
}

/// Pure parser used by tests and by [fetchRemoteRepo].
RemoteRepoDraft buildRemoteRepoFromPlugins(
  Uri uri,
  List<Object?> payload, {
  String? name,
}) {
  final List<RemoteSourceDraft> sources = <RemoteSourceDraft>[];
  String? author;
  for (final Object? raw in payload) {
    if (raw is! Map) continue;
    final Object? status = raw['status'];
    if (status is num && status == 0) continue;
    final String? sourceName = _text(raw['name']) ?? _text(raw['internalName']);
    if (sourceName == null) continue;
    final List<String> types = _stringList(raw['tvTypes']);
    final String? description =
        types.isNotEmpty ? types.join(' / ') : _text(raw['description']);
    final String? sourceUrl =
        _text(raw['url']) ?? _text(raw['apk']) ?? _text(raw['sourceCodeUrl']);
    final String? iconUrl =
        _text(raw['iconUrl']) ?? _text(raw['icon']) ?? _text(raw['logo']);
    final String language =
        _text(raw['language']) ?? _text(raw['lang']) ?? 'all';
    author ??= _firstAuthor(raw['authors']);
    sources.add(
      RemoteSourceDraft(
        name: sourceName,
        language: language,
        version: _versionLabel(raw['version']),
        description: description,
        domain: sourceUrl == null ? null : Uri.tryParse(sourceUrl)?.host,
        iconUrl: iconUrl,
        pluginUrl: sourceUrl,
        fileHash: _text(raw['fileHash']),
        internalName: _text(raw['internalName']),
        nsfw: raw['nsfw'] == true,
      ),
    );
  }
  if (sources.isEmpty) {
    throw const RemoteRepoException(
      'The repository did not list any usable sources.',
    );
  }
  final String repoName =
      name?.trim().isNotEmpty == true ? name!.trim() : _hostLabel(uri);
  return RemoteRepoDraft(
    name: repoName,
    author: author == null || author.isEmpty ? _hostLabel(uri) : author,
    sources: sources,
  );
}

/// Parses a Stremio addon manifest into a single addon entry.
RemoteRepoDraft buildRemoteRepoFromStremio(
  Uri uri,
  Map<String, dynamic> manifest,
) {
  final String name = _text(manifest['name']) ?? _hostLabel(uri);
  final List<String> types = _stringList(manifest['types']);
  final List<String> resources = <String>[];
  final Object? rawResources = manifest['resources'];
  if (rawResources is List) {
    for (final Object? resource in rawResources) {
      if (resource is String) {
        resources.add(resource);
      } else if (resource is Map) {
        final String? resourceName = _text(resource['name']);
        if (resourceName != null) resources.add(resourceName);
      }
    }
  }
  final List<String> labels = <String>[...types, ...resources];
  return RemoteRepoDraft(
    name: name,
    author: 'Stremio addon',
    sources: <RemoteSourceDraft>[
      RemoteSourceDraft(
        name: name,
        language: 'all',
        version: _versionLabel(manifest['version']),
        description: labels.isEmpty ? 'Stremio addon' : labels.join(' / '),
        domain: uri.host,
        iconUrl: _text(manifest['logo']),
      ),
    ],
  );
}

bool _looksLikeStremioManifest(Map<String, dynamic> manifest) {
  return _text(manifest['id']) != null &&
      _text(manifest['name']) != null &&
      (manifest['resources'] != null || manifest['catalogs'] != null);
}

Object? _decode(String body, Uri uri) {
  try {
    return jsonDecode(body);
  } catch (_) {
    throw RemoteRepoException(
      '${_hostLabel(uri)} did not return valid JSON.',
    );
  }
}

Future<String> _get(Uri uri) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'MOVEXA/0.1 (Android source metadata)';
  try {
    final HttpClientRequest request =
        await client.getUrl(uri).timeout(const Duration(seconds: 20));
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json,text/plain,*/*',
    );
    final HttpClientResponse response =
        await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RemoteRepoException(
        'Repository returned HTTP ${response.statusCode}.',
      );
    }
    const int limit = 8 * 1024 * 1024;
    final List<int> bytes = <int>[];
    await for (final List<int> chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > limit) {
        throw const RemoteRepoException('Repository manifest is too large.');
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
  } on RemoteRepoException {
    rethrow;
  } on SocketException {
    throw const RemoteRepoException(
      'Could not reach the repository. Check the connection and URL.',
    );
  } on HandshakeException {
    throw const RemoteRepoException(
      'The repository has an invalid HTTPS certificate.',
    );
  } on TimeoutException {
    throw const RemoteRepoException(
      'The repository took too long to respond. Try again.',
    );
  } on HttpException catch (error) {
    throw RemoteRepoException(
      'Could not load the repository (${error.message}).',
    );
  } finally {
    client.close(force: true);
  }
}

Uri _validatedUri(String input) {
  final String trimmed = input.trim();
  final Uri? uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'https' && uri.scheme != 'http')) {
    throw const RemoteRepoException(
      'Enter a full http(s) repository URL.',
    );
  }
  return uri;
}

String? _text(Object? value) {
  if (value is String) {
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is num) return value.toString();
  return null;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const <String>[];
  return <String>[
    for (final Object? item in value)
      if (item is String && item.trim().isNotEmpty) item.trim(),
  ];
}

String? _firstAuthor(Object? value) {
  if (value is String) return _text(value);
  if (value is List) {
    for (final Object? item in value) {
      final String? author = _text(item);
      if (author != null) return author;
    }
  }
  return null;
}

String _versionLabel(Object? value) {
  final String? text = _text(value);
  if (text == null) return 'v1.0.0';
  return text.startsWith('v') ? text : 'v$text';
}

String _hostLabel(Uri uri) {
  final String host = uri.host.replaceFirst('www.', '');
  return host.isEmpty ? 'Remote repository' : host;
}
