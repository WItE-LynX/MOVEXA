import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'source_models.dart' show SourceKind;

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
    this.kind,
    this.manifest,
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

  /// Content shelf this specific row serves, when the repository declares it
  /// (Mangayomi `itemType`, LNReader novel plugins, Mihon/Aniyomi rows). Null
  /// falls back to the ecosystem's selected kind.
  final SourceKind? kind;

  /// Normalized manifest row for runtimes that need the full metadata at
  /// install/load time (Mangayomi sources and LNReader plugins). Persisted on
  /// the [SourceEntry] so a cold start can rebuild the runtime source.
  final Map<String, dynamic>? manifest;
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
  const RemoteRepoException(this.message, {this.statusCode});

  final String message;

  /// HTTP status when the manifest request itself was rejected; lets
  /// [fetchRemoteRepo] fall back to a sibling index file only on 404/410.
  final int? statusCode;

  @override
  String toString() => message;
}

/// A retired repository that only publishes a "migrate elsewhere" row.
class _RetiredRepoException extends RemoteRepoException {
  const _RetiredRepoException(super.message);
}

/// Live replacement for a retired or permanently unreachable repository.
class _LegacyMirror {
  const _LegacyMirror({
    required this.mirror,
    required this.name,
    required this.author,
    this.direct = false,
  });

  final Uri mirror;
  final String name;
  final String author;

  /// Skips the primary request when the host is known to be shut down.
  final bool direct;
}

const String _yuzonoAnimeRepoUrl =
    'https://raw.githubusercontent.com/yuzono/anime-repo/repo/index.min.json';
const String _keiyoushiRepoUrl =
    'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json';

/// Maps legacy repository URLs whose upstream is gone or retired to the live
/// repository that replaced it.
///
/// * Kohi-den (`kohiden.xyz`) shut down and points its users at Yuzono Anime.
/// * Yuzono's manga repo now only ships an "Outdated App / migrate to
///   Keiyoushi" placeholder, so its index URL serves Keiyoushi instead.
_LegacyMirror? _legacyMirrorFor(Uri uri) {
  final String host = uri.host.toLowerCase();
  final String path = uri.path.toLowerCase();
  final bool github =
      host == 'raw.githubusercontent.com' || host == 'github.com';
  final bool kohiDen = host == 'kohiden.xyz' ||
      host.endsWith('.kohiden.xyz') ||
      (github && path.startsWith('/kohi-den/'));
  if (kohiDen) {
    return _LegacyMirror(
      mirror: Uri.parse(_yuzonoAnimeRepoUrl),
      name: 'Kohi-den (Yuzono)',
      author: 'Yuzono',
      direct: host != 'github.com' && host != 'raw.githubusercontent.com',
    );
  }
  if (github && path.startsWith('/yuzono/manga-repo/')) {
    return _LegacyMirror(
      mirror: Uri.parse(_keiyoushiRepoUrl),
      name: 'Yuzono (Keiyoushi)',
      author: 'Keiyoushi',
    );
  }
  return null;
}

typedef RemoteRepoLoader = Future<RemoteRepoDraft> Function(String url);

/// Test seam: supplies repository manifest bytes without touching the network.
@visibleForTesting
Future<Uint8List> Function(Uri uri)? debugRepoBytesLoader;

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
  final _LegacyMirror? legacy = _legacyMirrorFor(uri);
  if (legacy == null) return _fetchManifest(uri);
  if (legacy.direct) return _mirrorDraft(legacy);
  try {
    return await _fetchManifest(uri);
  } on RemoteRepoException {
    // The upstream repo moved, retired into a migration placeholder, or no
    // longer answers at all: serve its published replacement instead.
    return _mirrorDraft(legacy);
  }
}

Future<RemoteRepoDraft> _mirrorDraft(_LegacyMirror legacy) async {
  final RemoteRepoDraft mirrored = await _fetchManifest(legacy.mirror);
  return RemoteRepoDraft(
    name: legacy.name,
    author: legacy.author,
    sources: mirrored.sources,
  );
}

Future<RemoteRepoDraft> _fetchManifest(Uri uri) async {
  final List<Uri> candidates = _manifestCandidates(uri);
  RemoteRepoException? firstError;
  for (int index = 0; index < candidates.length; index++) {
    final Uri candidate = candidates[index];
    try {
      final Uint8List bytes = await _getBytes(candidate);
      final Object? decoded = _decodeBytes(bytes, candidate);
      return await _repoFromPayload(candidate, decoded);
    } on RemoteRepoException catch (error) {
      firstError ??= error;
      // Only a missing file falls back to a sibling index name. A manifest
      // that exists but is malformed is a real answer and is reported as-is.
      if (error.statusCode == 404 &&
          index + 1 < candidates.length) {
        continue;
      }
      rethrow;
    }
  }
  throw firstError ??
      const RemoteRepoException('The repository could not be read.');
}

/// Sibling manifest names to try when the requested index file is missing.
///
/// Repositories rotate between `index.pb` (gzipped protobuf), `index.json`
/// and `index.min.json`; a removed generation frequently returns HTTP 404
/// while a sibling still serves the same repository.
List<Uri> _manifestCandidates(Uri uri) {
  final String path = uri.path;
  final String lower = path.toLowerCase();
  final int slash = path.lastIndexOf('/');
  final String dir = slash >= 0 ? path.substring(0, slash + 1) : '';
  final String file = slash >= 0 ? path.substring(slash + 1) : path;
  final String lowerFile = file.toLowerCase();
  final List<String> siblings;
  if (lowerFile == 'index.min.json') {
    siblings = const <String>['index.pb', 'index.json'];
  } else if (lowerFile == 'index.json') {
    siblings = const <String>['index.pb', 'index.min.json'];
  } else if (lowerFile == 'index.pb') {
    siblings = const <String>['index.json', 'index.min.json'];
  } else {
    return <Uri>[uri];
  }
  if (lower.isEmpty) return <Uri>[uri];
  return <Uri>[
    uri,
    for (final String name in siblings) uri.replace(path: '$dir$name'),
  ];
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
    return _PluginListResult(
      uri,
      payload: _decodeBytes(await _getBytes(uri), uri),
    );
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
  for (final Object? rawEntry in payload) {
    if (rawEntry is! Map) continue;
    final Map<String, Object?> raw = <String, Object?>{
      for (final MapEntry<Object?, Object?> entry in rawEntry.entries)
        '${entry.key}': entry.value,
    };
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
    final String? rawIcon = _text(raw['iconUrl']) ??
        _text(raw['icon']) ??
        _text(raw['logo']) ??
        resourceIcon;

    // Mangayomi rows (`itemType`, `sourceCodeLanguage`, `sourceCodeUrl`)
    // carry the full manifest the Mangayomi runtime needs to install/load.
    if (_isMangayomiRow(raw)) {
      final int itemType = raw['itemType'] as int;
      final String? rawCodeUrl = _text(raw['sourceCodeUrl']);
      final String? codeUrl = _absoluteUrl(uri, rawCodeUrl);
      if (codeUrl == null || codeUrl.isEmpty) continue;
      final String? baseUrl = _text(raw['baseUrl']);
      final String? iconUrl = _absoluteUrl(uri, rawIcon);
      final Map<String, dynamic> manifest = _jsonSafeMap(raw)
        ..['sourceCodeUrl'] = codeUrl
        ..['iconUrl'] = iconUrl ?? ''
        ..['apiUrl'] = _text(raw['apiUrl']) ?? ''
        ..['_repository'] = uri.toString();
      final String language = _text(raw['lang']) ?? 'all';
      final String? notes = _text(raw['notes']);
      sources.add(
        RemoteSourceDraft(
          name: sourceName,
          language: language,
          version: _versionLabel(raw['version']),
          description: notes ??
              switch (itemType) {
                0 => 'Manga',
                1 => 'Anime',
                _ => 'Novel',
              },
          domain: _hostOf(baseUrl),
          iconUrl: iconUrl,
          pluginUrl: codeUrl,
          internalName: '${raw['id']}',
          nsfw: raw['isNsfw'] == true,
          kind: switch (itemType) {
            0 => SourceKind.manga,
            1 => SourceKind.streaming,
            _ => SourceKind.novel,
          },
          manifest: manifest,
        ),
      );
      continue;
    }

    // LNReader plugin rows are CommonJS novel plugins: `{id, name, site,
    // lang, version, url (plugin JS), iconUrl}`.
    final bool lnreaderRow = site != null &&
        _text(raw['id']) != null &&
        _text(raw['url']) != null &&
        raw['internalName'] == null &&
        raw['tvTypes'] == null &&
        raw['pkg'] == null &&
        raw['packageName'] == null;
    final String? sourceUrl = _pluginUrl(
      uri,
      raw,
      packageName: packageName,
      resourceApkUrl: apkUrl,
      resourceJarUrl: jarUrl,
    );
    final String? iconUrl = _absoluteUrl(uri, rawIcon);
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
    // Mihon/Aniyomi APK rows say which shelf they belong to even when the
    // repository is browsed from a mixed ecosystem.
    final bool apkRow = resources is Map ||
        raw['apk'] != null ||
        raw['pkg'] != null ||
        raw['packageName'] != null;
    final bool aniyomiRow = apkRow &&
        ((_text(raw['apk'])?.toLowerCase().startsWith('aniyomi-') ?? false) ||
            (packageName?.contains('.animeextension.') ?? false));
    final SourceKind? rowKind = lnreaderRow
        ? SourceKind.novel
        : apkRow
            ? (aniyomiRow ? SourceKind.streaming : SourceKind.manga)
            : null;
    final Map<String, dynamic>? manifest = lnreaderRow
        ? (_jsonSafeMap(raw)
          ..['url'] = sourceUrl ?? ''
          ..['iconUrl'] = iconUrl ?? ''
          ..['site'] = site
          ..['_repository'] = uri.toString())
        : null;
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
        internalName: lnreaderRow
            ? _text(raw['id'])
            : (_text(raw['internalName']) ?? packageName),
        nsfw: raw['nsfw'] == true ||
            raw['nsfw'] == 1 ||
            contentWarning == 'CONTENT_WARNING_NSFW',
        kind: rowKind,
        manifest: manifest,
      ),
    );
  }
  if (sources.isEmpty) {
    throw const RemoteRepoException(
      'The repository did not list any usable sources.',
    );
  }
  if (sources.every(
    (RemoteSourceDraft source) => _isRetiredPlaceholder(source.name),
  )) {
    throw const _RetiredRepoException(
      'This repository was retired upstream and now only shows a migration '
      'notice. Add the Keiyoushi manga repository instead: '
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json',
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

Object? _decodeBytes(Uint8List raw, Uri uri) {
  List<int> bytes = raw;
  if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
    try {
      bytes = gzip.decode(bytes);
    } catch (_) {
      throw RemoteRepoException(
        '${_hostLabel(uri)} returned a damaged compressed index.',
      );
    }
  }
  int start = 0;
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    start = 3;
  }
  while (start < bytes.length &&
      (bytes[start] == 0x20 ||
          bytes[start] == 0x0A ||
          bytes[start] == 0x0D ||
          bytes[start] == 0x09)) {
    start += 1;
  }
  final int first = start < bytes.length ? bytes[start] : -1;
  if (first == 0x7B || first == 0x5B) {
    try {
      final String body = utf8.decode(
        bytes.sublist(start),
        allowMalformed: true,
      );
      return jsonDecode(body);
    } catch (_) {
      throw RemoteRepoException(
        '${_hostLabel(uri)} did not return valid JSON.',
      );
    }
  }
  // Mihon/Tachiyomi `index.pb`: gzipped protobuf whose `extensionList` rows
  // mirror the JSON index (`name`, `packageName`, `resources`, `sources`).
  try {
    return _parseMihonProtobuf(Uint8List.fromList(bytes));
  } catch (_) {
    throw RemoteRepoException(
      '${_hostLabel(uri)} did not return a supported repository index.',
    );
  }
}

/// Minimal protobuf wire reader used for Mihon `index.pb` manifests.
class _PbField {
  const _PbField(this.field, this.wire, {this.varint, this.bytes});

  final int field;
  final int wire;
  final int? varint;
  final Uint8List? bytes;
}

List<_PbField> _pbFields(Uint8List data) {
  final List<_PbField> out = <_PbField>[];
  int offset = 0;
  int readVarint() {
    int result = 0;
    int shift = 0;
    while (true) {
      if (offset >= data.length || shift > 63) {
        throw const FormatException('bad varint');
      }
      final int byte = data[offset++];
      result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return result;
      shift += 7;
    }
  }

  while (offset < data.length) {
    final int tag = readVarint();
    final int field = tag >> 3;
    final int wire = tag & 7;
    if (field == 0) throw const FormatException('bad field');
    switch (wire) {
      case 0:
        out.add(_PbField(field, wire, varint: readVarint()));
      case 1:
        if (offset + 8 > data.length) {
          throw const FormatException('bad fixed64');
        }
        offset += 8;
      case 2:
        final int length = readVarint();
        if (offset + length > data.length) {
          throw const FormatException('bad length');
        }
        out.add(
          _PbField(
            field,
            wire,
            bytes: Uint8List.sublistView(data, offset, offset + length),
          ),
        );
        offset += length;
      case 5:
        if (offset + 4 > data.length) {
          throw const FormatException('bad fixed32');
        }
        offset += 4;
      default:
        throw const FormatException('bad wire type');
    }
  }
  return out;
}

String _pbString(Uint8List bytes) => utf8.decode(bytes, allowMalformed: true);

Map<String, dynamic> _parseMihonProtobuf(Uint8List bytes) {
  String? name;
  final List<Object?> extensions = <Object?>[];
  for (final _PbField field in _pbFields(bytes)) {
    if (field.wire != 2 || field.bytes == null) continue;
    if (field.field == 1) {
      name = _pbString(field.bytes!);
    } else if (field.field == 101) {
      for (final _PbField inner in _pbFields(field.bytes!)) {
        if (inner.wire != 2 || inner.field != 1 || inner.bytes == null) {
          continue;
        }
        final Map<String, dynamic>? row = _mihonExtensionFromPb(inner.bytes!);
        if (row != null) extensions.add(row);
      }
    }
  }
  if (extensions.isEmpty) {
    throw const FormatException('No extensions in protobuf index');
  }
  return <String, dynamic>{
    if (name != null && name.isNotEmpty) 'name': name,
    'extensionList': <String, dynamic>{'extensions': extensions},
  };
}

Map<String, dynamic>? _mihonExtensionFromPb(Uint8List bytes) {
  String? name;
  String? packageName;
  String? versionName;
  String? apkUrl;
  String? jarUrl;
  String? iconUrl;
  final List<Map<String, dynamic>> sources = <Map<String, dynamic>>[];
  for (final _PbField field in _pbFields(bytes)) {
    if (field.wire != 2 || field.bytes == null) continue;
    switch (field.field) {
      case 1:
        name = _pbString(field.bytes!);
      case 2:
        packageName = _pbString(field.bytes!);
      case 3:
        for (final _PbField res in _pbFields(field.bytes!)) {
          if (res.wire != 2 || res.bytes == null) continue;
          switch (res.field) {
            case 1:
              apkUrl = _pbString(res.bytes!);
            case 2:
              iconUrl = _pbString(res.bytes!);
            case 501:
              jarUrl = _pbString(res.bytes!);
          }
        }
      case 6:
        versionName = _pbString(field.bytes!);
      case 8:
        String? sourceName;
        String? language;
        String? homeUrl;
        for (final _PbField src in _pbFields(field.bytes!)) {
          if (src.wire != 2 || src.bytes == null) continue;
          switch (src.field) {
            case 2:
              sourceName = _pbString(src.bytes!);
            case 3:
              language = _pbString(src.bytes!);
            case 4:
              homeUrl = _pbString(src.bytes!);
          }
        }
        if (sourceName != null || homeUrl != null) {
          sources.add(<String, dynamic>{
            if (sourceName != null) 'name': sourceName,
            if (language != null) 'language': language,
            if (homeUrl != null) 'homeUrl': homeUrl,
          });
        }
    }
  }
  if (name == null ||
      packageName == null ||
      name.isEmpty ||
      packageName.isEmpty) {
    return null;
  }
  return <String, dynamic>{
    'name': name,
    'packageName': packageName,
    if (versionName != null) 'versionName': versionName,
    'resources': <String, dynamic>{
      if (apkUrl != null) 'apkUrl': apkUrl,
      if (jarUrl != null) 'jarUrl': jarUrl,
      if (iconUrl != null) 'iconUrl': iconUrl,
    },
    'sources': sources,
  };
}

Future<Uint8List> _getBytes(Uri uri) async {
  final Future<Uint8List> Function(Uri uri)? override = debugRepoBytesLoader;
  if (override != null) return override(uri);
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'MOVEXA/0.1 (Android source metadata)';
  try {
    final HttpClientRequest request =
        await client.getUrl(uri).timeout(const Duration(seconds: 20));
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json,application/x-protobuf,application/octet-stream,'
      'text/plain,*/*',
    );
    final HttpClientResponse response =
        await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.drain<void>().catchError((Object _) {});
      if (response.statusCode == 404 || response.statusCode == 410) {
        throw RemoteRepoException(
          'Repository returned HTTP ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      throw RemoteRepoException(
        'Repository returned HTTP ${response.statusCode}.',
      );
    }
    const int limit = 16 * 1024 * 1024;
    final BytesBuilder builder = BytesBuilder(copy: false);
    await for (final List<int> chunk in response) {
      builder.add(chunk);
      if (builder.length > limit) {
        throw const RemoteRepoException('Repository manifest is too large.');
      }
    }
    return builder.takeBytes();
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
  } on TlsException {
    throw const RemoteRepoException(
      'Could not open a secure connection to the repository.',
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

bool _isMangayomiRow(Map<String, Object?> raw) {
  final Object? itemType = raw['itemType'];
  return itemType is int &&
      itemType >= 0 &&
      itemType <= 2 &&
      raw['id'] is int &&
      raw['sourceCodeLanguage'] is int &&
      _text(raw['sourceCodeUrl']) != null &&
      _text(raw['baseUrl']) != null;
}

/// Converts a decoded JSON map to a `Map<String, dynamic>` containing only
/// JSON-encodable values so it can be persisted with the source entry.
Map<String, dynamic> _jsonSafeMap(Map<String, Object?> raw) {
  final Map<String, dynamic> result = <String, dynamic>{};
  raw.forEach((String key, Object? value) {
    try {
      jsonEncode(value);
      result[key] = value;
    } catch (_) {
      // Drop values that cannot round-trip through SharedPreferences JSON.
    }
  });
  return result;
}

bool _isRetiredPlaceholder(String name) {
  final String lower = name.trim().toLowerCase();
  return lower == 'outdated app' ||
      lower.contains('migrate to keiyoushi') ||
      lower == 'please migrate' ||
      lower.startsWith('update to mihon');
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
