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
    if (decoded['extensionList'] != null) {
      return buildRemoteRepoFromMihon(uri, decoded);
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

/// Parses a Mihon/Tachiyomi `index.json` repository.
///
/// The manifest wraps the extension rows in `extensionList.extensions`; each
/// row keeps its APK/icon URLs under `resources` and its manga source sites
/// under `sources`. Only metadata is imported. The extension code is never
/// downloaded or executed by this build.
RemoteRepoDraft buildRemoteRepoFromMihon(
  Uri uri,
  Map<String, dynamic> manifest,
) {
  final Object? extensionList = manifest['extensionList'];
  final Object? extensions =
      extensionList is Map ? extensionList['extensions'] : null;
  if (extensions is! List || extensions.isEmpty) {
    throw const RemoteRepoException(
      'The Mihon index did not list any extensions.',
    );
  }
  return buildRemoteRepoFromPlugins(
    uri,
    extensions,
    name: _text(manifest['name']),
    author: _repoAuthor(manifest),
  );
}

/// Pure parser used by tests and by [fetchRemoteRepo].
///
/// Handles CloudStream `repo.json` plugins, Aniyomi/Mihon extension rows and
/// LNReader plugin rows. Optional fields are read defensively because each
/// repository generation names them slightly differently.
RemoteRepoDraft buildRemoteRepoFromPlugins(
  Uri uri,
  List<Object?> payload, {
  String? name,
  String? author,
}) {
  final List<RemoteSourceDraft> sources = <RemoteSourceDraft>[];
  for (final Object? raw in payload) {
    if (raw is! Map) continue;
    final Object? status = raw['status'];
    if (status is num && status == 0) continue;
    final String? sourceName = _text(raw['name']) ?? _text(raw['internalName']);
    if (sourceName == null) continue;
    final List<String> types = _stringList(raw['tvTypes']);
    final Object? resources = raw['resources'];
    final String? apkUrl = resources is Map ? _text(resources['apkUrl']) : null;
    final String? jarUrl = resources is Map ? _text(resources['jarUrl']) : null;
    final String? resourceIcon =
        resources is Map ? _text(resources['iconUrl']) : null;
    final List<String> sourceLanguages = _mapTexts(raw['sources'], 'language');
    final List<String> sourceUrls = _mapTexts(raw['sources'], 'homeUrl');
    final String? site = _text(raw['site']);
    // The current index uses `packageName`; the retired `index.min.json`
    // generation used `pkg`. Accept both so older custom repos keep working.
    final String? packageName =
        _text(raw['packageName']) ?? _text(raw['pkg']);
    final String? contentWarning = _text(raw['contentWarning']);
    final String? sourceUrl = _absoluteUrl(
      uri,
      _text(raw['url']) ??
          _text(raw['apk']) ??
          apkUrl ??
          jarUrl ??
          _text(raw['sourceCodeUrl']),
    );
    final String? iconUrl = _absoluteUrl(
      uri,
      _text(raw['iconUrl']) ??
          _text(raw['icon']) ??
          _text(raw['logo']) ??
          resourceIcon,
    );
    final String language = _text(raw['language']) ??
        _text(raw['lang']) ??
        _preferredLanguage(sourceLanguages);
    String? description;
    if (types.isNotEmpty) {
      description = types.join(' / ');
    } else if (site != null) {
      description = _hostOf(site) ?? site;
    } else if (contentWarning != null &&
        contentWarning != 'CONTENT_WARNING_SAFE') {
      description = switch (contentWarning) {
        'CONTENT_WARNING_NSFW' => 'NSFW content',
        'CONTENT_WARNING_MIXED' => 'Mixed content',
        _ => null,
      };
    }
    if (description == null && sourceUrls.isNotEmpty) {
      description = _hostOf(sourceUrls.first);
    }
    final String? domain = _hostOf(site) ??
        (sourceUrls.isEmpty ? null : _hostOf(sourceUrls.first)) ??
        _hostOf(sourceUrl);
    author ??= _firstAuthor(raw['authors']) ?? _text(raw['author']);
    sources.add(
      RemoteSourceDraft(
        name: sourceName,
        language: language,
        version: _versionLabel(raw['version'] ?? raw['versionName']),
        description: description,
        domain: domain,
        iconUrl: iconUrl,
        pluginUrl: sourceUrl,
        fileHash: _text(raw['fileHash']) ?? _text(raw['hash']),
        internalName: _text(raw['internalName']) ?? packageName,
        nsfw: raw['nsfw'] == true || contentWarning == 'CONTENT_WARNING_NSFW',
      ),
    );
  }
  if (sources.isEmpty) {
    throw const RemoteRepoException(
      'The repository did not list any usable sources.',
    );
  }
  final String repoName =
      name?.trim().isNotEmpty == true ? name!.trim() : _repoLabel(uri);
  return RemoteRepoDraft(
    name: repoName,
    author: author == null || author.isEmpty ? _repoLabel(uri) : author,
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

/// Repository indexes may list `apk`/icon paths relative to the index file.
/// Resolve those against [base] while leaving absolute URLs untouched.
String? _absoluteUrl(Uri base, String? value) {
  if (value == null || value.isEmpty) return null;
  final Uri? parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) return value;
  try {
    return base.resolve(value).toString();
  } catch (_) {
    return value;
  }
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

String? _repoAuthor(Map<String, dynamic> manifest) {
  final String? author = _text(manifest['author']);
  if (author != null) return author;
  final Object? contact = manifest['contact'];
  if (contact is Map) {
    final String? site = _text(contact['website']) ?? _text(contact['discord']);
    if (site != null) {
      return site
          .replaceFirst(RegExp(r'^https?://'), '')
          .replaceFirst(RegExp(r'/*$'), '');
    }
  }
  return _text(manifest['name']);
}

List<String> _mapTexts(Object? value, String key) {
  if (value is! List) return const <String>[];
  return <String>[
    for (final Object? item in value)
      if (item is Map)
        if (_text(item[key]) case final String text) text,
  ];
}

String _preferredLanguage(List<String> values) {
  if (values.isEmpty) return 'all';
  for (final String preferred in const <String>['en', 'all']) {
    if (values.contains(preferred)) return preferred;
  }
  return values.first;
}

String? _hostOf(String? value) {
  if (value == null) return null;
  final Uri? uri = Uri.tryParse(value.trim());
  final String host = uri?.host.replaceFirst('www.', '') ?? '';
  return host.isEmpty ? null : host;
}

String _repoLabel(Uri uri) {
  if (uri.host == 'raw.githubusercontent.com') {
    final String owner =
        uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.toLowerCase();
    if (owner == 'lnreader') return 'LNReader plugins';
    if (owner == 'keiyoushi') return 'Keiyoushi extensions';
  }
  return _hostLabel(uri);
}

String _hostLabel(Uri uri) {
  final String host = uri.host.replaceFirst('www.', '');
  return host.isEmpty ? 'Remote repository' : host;
}
