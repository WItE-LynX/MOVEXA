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
/// * A MOVEXA providers `index.json` with a `sources` (or `providers`) list of
///   JavaScript provider entries.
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
    if (_looksLikeMovexaManifest(decoded)) {
      return buildRemoteRepoFromMovexa(uri, decoded);
    }
    final Object? lists = decoded['pluginLists'];
    if (lists is List && lists.isNotEmpty) {
      return _repoFromPluginLists(
        uri,
        lists,
        name: _text(decoded['name']),
        author: _declaredAuthor(decoded),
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

class _PluginListResult {
  const _PluginListResult(this.uri, {this.payload, this.error});

  final Uri uri;
  final Object? payload;
  final Object? error;
}

Future<_PluginListResult> _fetchPluginList(Uri uri) async {
  try {
    return _PluginListResult(uri, payload: _decode(await _get(uri), uri));
  } on RemoteRepoException catch (error) {
    return _PluginListResult(uri, error: error);
  } catch (_) {
    return _PluginListResult(
      uri,
      error: const RemoteRepoException(
        'Could not read a repository plugin list.',
      ),
    );
  }
}

/// Reads a CloudStream `pluginLists` array.
///
/// Each entry is normally a URL to a plugin list JSON file, but older and
/// hand-written repositories also inline the rows directly (or wrap them in
/// `{plugins: [...]}`). Relative list URLs resolve against the manifest, and
/// every row resolves against the list file that declared it: many repos keep
/// `repo.json` in the root while `plugins.json` lives in `builds/`, so using
/// the manifest as the base produced dead download URLs. One stale or dead
/// list no longer hides the sources published by the other lists.
Future<RemoteRepoDraft> _repoFromPluginLists(
  Uri manifestUri,
  List<Object?> lists, {
  String? name,
  String? author,
}) async {
  const int maxLists = 32;
  final List<Uri> listUris = <Uri>[];
  final List<Object?> inlineRows = <Object?>[];
  Object? firstError;
  for (final Object? entry in lists) {
    if (entry is String) {
      final String trimmed = entry.trim();
      if (trimmed.isEmpty) continue;
      final String? absolute = _absoluteUrl(manifestUri, trimmed);
      if (absolute == null) continue;
      try {
        if (listUris.length < maxLists) {
          listUris.add(_validatedUri(absolute));
        }
      } on RemoteRepoException catch (error) {
        firstError ??= error;
      }
    } else if (entry is List) {
      inlineRows.addAll(entry);
    } else if (entry is Map) {
      final Object? nested = entry['plugins'];
      if (nested is List) {
        inlineRows.addAll(nested);
      } else {
        inlineRows.add(entry);
      }
    }
  }
  final List<_PluginListResult> results =
      await Future.wait<_PluginListResult>(<Future<_PluginListResult>>[
    for (final Uri listUri in listUris) _fetchPluginList(listUri),
  ]);
  final List<RemoteRepoDraft> drafts = <RemoteRepoDraft>[];
  for (final _PluginListResult result in results) {
    if (result.error != null) {
      firstError ??= result.error;
      continue;
    }
    final Object? payload = result.payload;
    final List<Object?> rows;
    if (payload is List) {
      rows = List<Object?>.from(payload);
    } else if (payload is Map && payload['plugins'] is List) {
      rows = List<Object?>.from(payload['plugins'] as List);
    } else {
      continue;
    }
    if (rows.isEmpty) continue;
    try {
      drafts.add(
        buildRemoteRepoFromPlugins(
          result.uri,
          rows,
          name: name,
          author: author,
        ),
      );
    } on RemoteRepoException catch (error) {
      firstError ??= error;
    }
  }
  if (inlineRows.isNotEmpty) {
    try {
      drafts.add(
        buildRemoteRepoFromPlugins(
          manifestUri,
          inlineRows,
          name: name,
          author: author,
        ),
      );
    } on RemoteRepoException catch (error) {
      firstError ??= error;
    }
  }
  if (drafts.isEmpty) {
    final Object? error = firstError;
    if (error is RemoteRepoException) throw error;
    throw const RemoteRepoException(
      'The repository did not return any sources.',
    );
  }
  final List<RemoteSourceDraft> sources = <RemoteSourceDraft>[];
  final Set<String> seen = <String>{};
  for (final RemoteRepoDraft draft in drafts) {
    for (final RemoteSourceDraft source in draft.sources) {
      final String url = source.pluginUrl ?? '';
      final String id = source.internalName ?? '';
      if ((url.isNotEmpty || id.isNotEmpty) &&
          !seen.add('$id|$url')) {
        continue;
      }
      sources.add(source);
    }
  }
  final String repoName =
      name != null && name.trim().isNotEmpty ? name.trim() : drafts.first.name;
  final String repoAuthor = author != null && author.isNotEmpty
      ? author
      : drafts.first.author;
  return RemoteRepoDraft(
    name: repoName,
    author: repoAuthor,
    sources: sources,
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

/// Recognises the MOVEXA providers manifest (`index.json`).
///
/// The manifest carries a `sources` (or `providers`) array whose rows point at
/// JavaScript provider files. Rows from other shapes (CloudStream `plugins`,
/// Stremio addons, Mihon `extensionList`) are filtered out earlier.
bool _looksLikeMovexaManifest(Map<String, dynamic> manifest) {
  final Object? raw = manifest['sources'] ?? manifest['providers'];
  if (raw is! List) return false;
  for (final Object? row in raw) {
    if (row is! Map) continue;
    if (row['resources'] != null || row['extensionList'] != null) continue;
    final String? file = _text(row['url']) ??
        _text(row['file']) ??
        _text(row['path']) ??
        _text(row['pluginUrl']);
    if (file != null && file.toLowerCase().split('?').first.endsWith('.js')) {
      return true;
    }
  }
  // An empty MOVEXA manifest is still valid, as long as it is not a
  // CloudStream/Stremio shape (those keys were already handled above).
  return raw.isEmpty &&
      (_text(manifest['schema']) == 'movexa-providers' ||
          _text(manifest['providerRuntime']) == 'movexa-js');
}

/// Parses a MOVEXA providers `index.json` manifest.
///
/// Each row describes one JavaScript provider: `id` is the stable provider
/// token stored in `__providers[id]`, `url`/`file` is the `.js` file resolved
/// against the manifest location, and optional `sha256`/`hash` pins the file
/// contents. Only metadata is imported here; a provider is downloaded when the
/// user installs it.
RemoteRepoDraft buildRemoteRepoFromMovexa(
  Uri uri,
  Map<String, dynamic> manifest,
) {
  final Object? raw = manifest['sources'] ?? manifest['providers'];
  if (raw is! List || raw.isEmpty) {
    throw const RemoteRepoException(
      'The MOVEXA repository did not list any providers.',
    );
  }
  final List<RemoteSourceDraft> sources = <RemoteSourceDraft>[];
  final Set<String> seenIds = <String>{};
  for (final Object? entry in raw) {
    if (entry is! Map) continue;
    final String? file = _text(entry['url']) ??
        _text(entry['file']) ??
        _text(entry['path']) ??
        _text(entry['pluginUrl']);
    // A provider row without any file URL can never be downloaded or run; it
    // must not surface as a dead source in an added repository.
    if (file == null) continue;
    String? id = _text(entry['id']) ?? _text(entry['internalName']);
    id ??= _fileNameStem(file);
    if (id == null) continue;
    id = id.toLowerCase();
    if (!seenIds.add(id)) continue;
    final String? absoluteFile = _absoluteUrl(uri, file);
    final List<String> kinds = _stringList(entry['tvTypes']);
    final String? description = _text(entry['description']) ??
        _text(entry['type']) ??
        (kinds.isEmpty ? null : kinds.join(' / '));
    final String name = _text(entry['name']) ?? id;
    final String? rawHash = _text(entry['sha256']) ?? _text(entry['hash']);
    final String? fileHash = rawHash == null
        ? null
        : (rawHash.startsWith('sha256-') ? rawHash : 'sha256-$rawHash');
    final String? domain = _text(entry['domain']) ??
        _text(entry['baseUrl']) ??
        _text(entry['site']);
    sources.add(
      RemoteSourceDraft(
        name: name,
        language: _text(entry['lang']) ??
            _text(entry['language']) ??
            _preferredLanguage(_stringList(entry['languages'])),
        version: _versionLabel(entry['version'] ?? entry['versionName']),
        description: description,
        domain: domain == null ? null : (_hostOf(domain) ?? domain),
        iconUrl: _absoluteUrl(
          uri,
          _text(entry['icon']) ?? _text(entry['iconUrl']) ?? _text(entry['logo']),
        ),
        pluginUrl: absoluteFile,
        fileHash: fileHash,
        internalName: id,
        nsfw: entry['nsfw'] == true,
      ),
    );
  }
  if (sources.isEmpty) {
    throw const RemoteRepoException(
      'The MOVEXA repository did not list any usable providers.',
    );
  }
  final String? repoName = _text(manifest['name']);
  final String fallbackName = _repoLabel(uri);
  return RemoteRepoDraft(
    name: repoName ?? fallbackName,
    author: _text(manifest['author']) ??
        _repoAuthor(manifest) ??
        repoName ??
        fallbackName,
    sources: sources,
  );
}

String? _fileNameStem(String? url) {
  if (url == null || url.isEmpty) return null;
  final String path = Uri.tryParse(url)?.path ?? url;
  final String file = path.split('/').last;
  if (!file.toLowerCase().endsWith('.js')) return null;
  final String stem = file.substring(0, file.length - 3).trim();
  return stem.isEmpty ? null : stem;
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
    final String? packageName = _text(raw['packageName']) ?? _text(raw['pkg']);
    final String? contentWarning = _text(raw['contentWarning']);
    final String? sourceUrl = _pluginUrl(
      uri,
      raw,
      packageName: packageName,
      resourceApkUrl: apkUrl,
      resourceJarUrl: jarUrl,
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

/// Resolves the extension binary advertised by one repository row.
///
/// Aniyomi indexes list only the APK file name in `apk`; the actual files live
/// in the sibling `apk/` directory of the index (`repo/index.min.json` ->
/// `repo/apk/<name>.apk`). Legacy Mihon `index.min.json` rows also use `apk`
/// but keep the file next to the index, so the package name decides which
/// layout applies. Absolute URLs are always left untouched.
String? _pluginUrl(
  Uri base,
  Map<Object?, Object?> raw, {
  required String? packageName,
  required String? resourceApkUrl,
  required String? resourceJarUrl,
}) {
  final String? explicitUrl = _text(raw['url']);
  if (explicitUrl != null) return _absoluteUrl(base, explicitUrl);

  final String? apk = _text(raw['apk']);
  if (apk != null) {
    final Uri? parsed = Uri.tryParse(apk);
    final bool bareName = parsed != null &&
        !parsed.hasScheme &&
        !apk.contains('/') &&
        !apk.contains('\\');
    final bool animePackage =
        packageName?.contains('.animeextension.') == true;
    if (bareName && animePackage) {
      return _absoluteUrl(base.resolve('apk/'), apk);
    }
    return _absoluteUrl(base, apk);
  }

  return _absoluteUrl(
    base,
    resourceApkUrl ?? resourceJarUrl ?? _text(raw['sourceCodeUrl']),
  );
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

String? _declaredAuthor(Map<String, dynamic> manifest) {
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
  return null;
}

String? _repoAuthor(Map<String, dynamic> manifest) =>
    _declaredAuthor(manifest) ?? _text(manifest['name']);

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
    final String repo = uri.pathSegments.length > 1
        ? uri.pathSegments[1].toLowerCase()
        : '';
    if (owner == 'wite-lynx' && repo == 'movexa-providers') {
      return 'MOVEXA providers';
    }
  }
  if (uri.host == 'github.com' || uri.host == 'codeberg.org') {
    final String repo =
        uri.pathSegments.length > 1 ? uri.pathSegments[1].toLowerCase() : '';
    if (repo == 'movexa-providers') return 'MOVEXA providers';
  }
  return _hostLabel(uri);
}

String _hostLabel(Uri uri) {
  final String host = uri.host.replaceFirst('www.', '');
  return host.isEmpty ? 'Remote repository' : host;
}
