import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/settings/app_settings.dart';
import 'source_capabilities.dart';
import 'source_host.dart';
import 'source_models.dart';
import 'source_network.dart';

/// Local source-manager state.
///
/// Everything is stored through [AppSettingsController] in SharedPreferences.
/// Remote repository *metadata* can be imported through [addRemoteRepo].
/// Installed CloudStream `.cs3` extensions are executed by the native
/// extension host; this class only keeps their provider/path bookkeeping.
class SourceLibrary {
  SourceLibrary(this.settings) : capabilities = SourceCapabilityStore(settings);

  /// Bumped when a source is installed, removed, enabled, disabled or updated.
  /// Poster badges listen so a newly installed MovieBox immediately asks the
  /// detector to recheck titles that previously had no language evidence.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static const String _installEpochKey = 'sources.installEpoch';

  /// Persisted counter that changes whenever the installed-source set changes.
  /// The detector keeps a title's *miss* valid only for the epoch it was
  /// recorded in, so installing a new provider (MovieBox) rechecks the next
  /// poster instead of waiting for the miss cooldown to expire.
  int get installEpoch => settings.getPref<int>(_installEpochKey, 0);

  void _markSourcesChanged() {
    settings.setPrefInt(_installEpochKey, installEpoch + 1);
    revision.value++;
  }

  final AppSettingsController settings;
  final SourceCapabilityStore capabilities;

  List<SourceEcosystem> get ecosystems => kSourceEcosystems;

  SourceEcosystem ecosystemById(String id) {
    return kSourceEcosystems.firstWhere(
      (SourceEcosystem ecosystem) => ecosystem.id == id,
      orElse: () => kSourceEcosystems.first,
    );
  }

  List<SourceRepo> reposFor(SourceEcosystem ecosystem) {
    return <SourceRepo>[...ecosystem.repos, ...customRepos(ecosystem.id)];
  }

  List<SourceEntry> get allSources => <SourceEntry>[
        for (final SourceEcosystem ecosystem in kSourceEcosystems)
          for (final SourceRepo repo in reposFor(ecosystem)) ...repo.sources,
      ];

  SourceEntry? sourceById(String id) {
    for (final SourceEntry source in allSources) {
      if (source.id == id) return source;
    }
    return null;
  }

  SourceRepo? repoById(String id) {
    for (final SourceEcosystem ecosystem in kSourceEcosystems) {
      for (final SourceRepo repo in reposFor(ecosystem)) {
        if (repo.id == id) return repo;
      }
    }
    return null;
  }

  // -------------------------------------------------------------------------
  // Install / enable state
  // -------------------------------------------------------------------------

  bool repoInstalled(SourceRepo repo) {
    return settings.getPref<bool>(
      'sources.repo.${repo.id}.installed',
      repo.defaultInstalled,
    );
  }

  bool sourceInstalled(SourceEntry source) {
    return settings.getPref<bool>(
      'sources.source.${source.id}.installed',
      source.defaultInstalled,
    );
  }

  bool sourceEnabled(SourceEntry source) {
    return settings.getPref<bool>(
      'sources.source.${source.id}.enabled',
      source.defaultEnabled,
    );
  }

  void setSourceEnabled(SourceEntry source, bool value) {
    settings.setPrefBool('sources.source.${source.id}.enabled', value);
    _markSourcesChanged();
  }

  void setSourceInstalled(SourceEntry source, bool value) {
    settings.setPrefBool('sources.source.${source.id}.installed', value);
    settings.setPrefBool('sources.source.${source.id}.enabled', value);
    if (value) {
      settings.setPrefBool('sources.repo.${source.repoId}.installed', true);
    }
    _markSourcesChanged();
  }

  /// Pinned sources: the per-title picker and the Sources shelf
  /// sort these above the normal list. Pins survive reinstalls because they are
  /// stored through the same preferences as install/enable state.
  bool sourcePinned(SourceEntry source) {
    return settings.getPref<bool>(
      'sources.source.${source.id}.pinned',
      false,
    );
  }

  void setSourcePinned(SourceEntry source, bool value) {
    settings.setPrefBool('sources.source.${source.id}.pinned', value);
  }

  /// The provider ecosystem that owns [source], used for the All / CloudStream
  /// / Mihon tabs in the source picker.
  SourceEcosystem? ecosystemForSource(SourceEntry source) {
    for (final SourceEcosystem ecosystem in kSourceEcosystems) {
      for (final SourceRepo repo in reposFor(ecosystem)) {
        if (repo.id == source.repoId) return ecosystem;
      }
    }
    return null;
  }

  void setRepoInstalled(SourceRepo repo, bool value) {
    settings.setPrefBool('sources.repo.${repo.id}.installed', value);
    for (final SourceEntry source in repo.sources) {
      settings.setPrefBool('sources.source.${source.id}.installed', value);
      settings.setPrefBool('sources.source.${source.id}.enabled', value);
    }
    _markSourcesChanged();
  }

  // -------------------------------------------------------------------------
  // Loaded extension binaries (CloudStream .cs3)
  // -------------------------------------------------------------------------

  /// Records which native provider an installed extension registered and where
  /// its `.cs3` file lives, so scraping can reload it on demand.
  void recordExtensionInstall(
    SourceEntry source, {
    required String provider,
    required String path,
  }) {
    settings.setPrefString('sources.ext.${source.id}.provider', provider);
    settings.setPrefString('sources.ext.${source.id}.path', path);
    _markSourcesChanged();
  }

  String extensionProvider(SourceEntry source) {
    return settings.getPref<String>(
      'sources.ext.${source.id}.provider',
      source.internalName ?? source.name,
    );
  }

  String? extensionPath(SourceEntry source) {
    final String path = settings.getPref<String>(
      'sources.ext.${source.id}.path',
      '',
    );
    return path.isEmpty ? null : path;
  }

  void clearExtensionInstall(SourceEntry source) {
    settings.setPrefString('sources.ext.${source.id}.provider', '');
    settings.setPrefString('sources.ext.${source.id}.path', '');
    _markSourcesChanged();
  }

  String sourceVersion(SourceEntry source) {
    return settings.getPref<String>(
      'sources.source.${source.id}.version',
      source.version,
    );
  }

  bool sourceHasUpdate(SourceEntry source) {
    final String? latest = source.latestVersion;
    return sourceInstalled(source) &&
        latest != null &&
        latest.isNotEmpty &&
        latest != sourceVersion(source);
  }

  void updateSource(SourceEntry source) {
    final String? latest = source.latestVersion;
    if (latest == null || latest.isEmpty) return;
    settings.setPrefString('sources.source.${source.id}.version', latest);
    settings.setPrefBool('sources.source.${source.id}.installed', true);
    settings.setPrefBool('sources.source.${source.id}.enabled', true);
    _markSourcesChanged();
  }

  int installedSourceCount(SourceEcosystem ecosystem) {
    int count = 0;
    for (final SourceRepo repo in reposFor(ecosystem)) {
      for (final SourceEntry source in repo.sources) {
        if (sourceInstalled(source)) count++;
      }
    }
    return count;
  }

  int installedRepoCount(SourceEcosystem ecosystem) {
    return reposFor(ecosystem)
        .where((SourceRepo repo) => repoInstalled(repo))
        .length;
  }

  int updateCount(SourceEcosystem ecosystem) {
    int count = 0;
    for (final SourceRepo repo in reposFor(ecosystem)) {
      for (final SourceEntry source in repo.sources) {
        if (sourceHasUpdate(source)) count++;
      }
    }
    return count;
  }

  int get readySourceCount {
    int count = 0;
    for (final SourceEcosystem ecosystem in kSourceEcosystems) {
      count += installedSourceCount(ecosystem);
    }
    return count;
  }

  int get readyEcosystemCount {
    return kSourceEcosystems
        .where(
            (SourceEcosystem ecosystem) => installedSourceCount(ecosystem) > 0)
        .length;
  }

  int get totalUpdates {
    int count = 0;
    for (final SourceEcosystem ecosystem in kSourceEcosystems) {
      count += updateCount(ecosystem);
    }
    return count;
  }

  List<SourceEntry> get installedSources {
    return allSources
        .where((SourceEntry source) => sourceInstalled(source))
        .toList(growable: false);
  }

  // -------------------------------------------------------------------------
  // Priority
  // -------------------------------------------------------------------------

  List<SourceEntry> get prioritySources {
    final List<SourceEntry> installed = installedSources.toList();
    final List<String> ids = settings
        .getPref<String>('sources.priority', '')
        .split(',')
        .where((String id) => id.isNotEmpty)
        .toList();
    final List<SourceEntry> catalog = allSources;
    final Map<String, int> seedIndex = <String, int>{
      for (int index = 0; index < catalog.length; index++)
        catalog[index].id: index,
    };
    installed.sort((SourceEntry a, SourceEntry b) {
      final int indexA = ids.indexOf(a.id);
      final int indexB = ids.indexOf(b.id);
      if (indexA == -1 && indexB == -1) {
        return (seedIndex[a.id] ?? 999).compareTo(seedIndex[b.id] ?? 999);
      }
      if (indexA == -1) return 1;
      if (indexB == -1) return -1;
      return indexA.compareTo(indexB);
    });
    return installed;
  }

  void setPriority(List<SourceEntry> sources) {
    settings.setPrefString(
      'sources.priority',
      sources.map((SourceEntry source) => source.id).join(','),
    );
  }

  /// Put the source that was observed offering the most audio and subtitle
  /// languages first. Ties keep the user's manual order.
  bool get smartPriority =>
      settings.getPref<bool>('sources.smartPriority', true);

  void setSmartPriority(bool value) {
    settings.setPrefBool('sources.smartPriority', value);
  }

  /// Manual order, then observed language richness. Unmeasured sources keep
  /// their manual position; no counts are invented for them.
  List<SourceEntry> get rankedSources {
    final List<SourceEntry> manual = prioritySources;
    if (!smartPriority) return manual;
    final Map<String, int> manualIndex = <String, int>{
      for (int index = 0; index < manual.length; index++)
        manual[index].id: index,
    };
    final Map<String, int> score = <String, int>{
      for (final SourceEntry source in manual)
        source.id: capabilities.read(source).score,
    };
    final List<SourceEntry> ranked = manual.toList();
    ranked.sort((SourceEntry a, SourceEntry b) {
      final int byScore = score[b.id]!.compareTo(score[a.id]!);
      if (byScore != 0) return byScore;
      return manualIndex[a.id]!.compareTo(manualIndex[b.id]!);
    });
    return ranked;
  }

  /// The order Auto Resolve and the Priority screen use.
  List<SourceEntry> get resolveSources => rankedSources;

  int get priorityLimit {
    return settings.getPref<int>('sources.priorityLimit', 10).clamp(3, 20);
  }

  void setPriorityLimit(int value) {
    settings.setPrefInt('sources.priorityLimit', value.clamp(3, 20));
  }

  // -------------------------------------------------------------------------
  // Global source settings
  // -------------------------------------------------------------------------

  bool get sourceUpdates => settings.getPref<bool>('sources.updates', true);

  void setSourceUpdates(bool value) {
    settings.setPrefBool('sources.updates', value);
  }

  bool get autoUpdateExtensions =>
      settings.getPref<bool>('sources.autoUpdate', false);

  void setAutoUpdateExtensions(bool value) {
    settings.setPrefBool('sources.autoUpdate', value);
  }

  /// Search installed sources as soon as a title page opens. On by default;
  /// the per-source enabled switches and Source Priority still decide which
  /// providers are asked.
  bool get autoResolveOnOpen =>
      settings.getPref<bool>('sources.autoResolveOnOpen', true);

  void setAutoResolveOnOpen(bool value) {
    settings.setPrefBool('sources.autoResolveOnOpen', value);
  }

  String get region => settings.metadataRegion;

  void setRegion(String code) {
    settings.metadataRegion = code;
  }

  // -------------------------------------------------------------------------
  // Language filters
  // -------------------------------------------------------------------------

  Set<String> ecosystemLanguages(SourceEcosystem ecosystem) {
    final String raw =
        settings.getPref<String>('sources.languages.${ecosystem.id}', '');
    if (raw.isEmpty) return <String>{};
    return raw.split(',').where((String item) => item.isNotEmpty).toSet();
  }

  void setEcosystemLanguages(
    SourceEcosystem ecosystem,
    Set<String> languages,
  ) {
    settings.setPrefString(
      'sources.languages.${ecosystem.id}',
      languages.join(','),
    );
  }

  // -------------------------------------------------------------------------
  // Per-source preferences
  // -------------------------------------------------------------------------

  String sourceLanguage(SourceEntry source) {
    return settings.getPref<String>(
      'sources.pref.${source.id}.language',
      source.language,
    );
  }

  void setSourceLanguage(SourceEntry source, String value) {
    settings.setPrefString('sources.pref.${source.id}.language', value);
  }

  String sourceQuality(SourceEntry source) {
    return settings.getPref<String>(
      'sources.pref.${source.id}.quality',
      'Auto',
    );
  }

  void setSourceQuality(SourceEntry source, String value) {
    settings.setPrefString('sources.pref.${source.id}.quality', value);
  }

  bool sourcePrefersDubbed(SourceEntry source) {
    return settings.getPref<bool>(
      'sources.pref.${source.id}.dubbed',
      false,
    );
  }

  void setSourcePrefersDubbed(SourceEntry source, bool value) {
    settings.setPrefBool('sources.pref.${source.id}.dubbed', value);
  }

  bool sourceAdultFilter(SourceEntry source) {
    return settings.getPref<bool>(
      'sources.pref.${source.id}.adult',
      false,
    );
  }

  void setSourceAdultFilter(SourceEntry source, bool value) {
    if (settings.profileKidsMode && value) return;
    settings.setPrefBool('sources.pref.${source.id}.adult', value);
  }

  void resetSourcePrefs(SourceEntry source) {
    settings.resetPrefs(<String>[
      'sources.pref.${source.id}.language',
      'sources.pref.${source.id}.quality',
      'sources.pref.${source.id}.dubbed',
      'sources.pref.${source.id}.adult',
    ]);
  }

  // -------------------------------------------------------------------------
  // Local health preview
  // -------------------------------------------------------------------------

  SourceHealthStatus healthFor(SourceEntry source) {
    final int hash = source.id.codeUnits.fold<int>(
      0,
      (int sum, int unit) => sum + unit,
    );
    const List<SourceHealthState> states = <SourceHealthState>[
      SourceHealthState.healthy,
      SourceHealthState.healthy,
      SourceHealthState.dead,
      SourceHealthState.timedOut,
    ];
    final SourceHealthState state = states[hash % states.length];
    return SourceHealthStatus(
      state: state,
      results: state == SourceHealthState.healthy ? 12 + (hash % 19) : 0,
    );
  }

  // -------------------------------------------------------------------------
  // Custom repositories (local preview only)
  // -------------------------------------------------------------------------

  List<SourceRepo> customRepos(String ecosystemId) {
    final String raw =
        settings.getPref<String>('sources.custom.$ecosystemId', '');
    if (raw.isEmpty) return const <SourceRepo>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <SourceRepo>[];
      return <SourceRepo>[
        for (final Object? item in decoded)
          if (item is Map<String, dynamic>) _customRepoFromJson(item),
      ];
    } catch (_) {
      return const <SourceRepo>[];
    }
  }

  SourceRepo _customRepoFromJson(Map<String, dynamic> item) {
    final String id = item['id'] as String? ?? 'custom';
    final String name = item['name'] as String? ?? 'Repository';
    final SourceKind kind = _kindFromName(item['kind'] as String?);
    final List<SourceEntry> sources = _sourcesFromJson(item['sources'], id);
    return SourceRepo(
      id: id,
      name: name,
      author: item['author'] as String? ?? 'Local',
      url: item['url'] as String?,
      sources: sources.isEmpty ? _previewSources(id, kind) : sources,
      defaultInstalled: false,
      isCustom: true,
      previewKind: kind,
    );
  }

  List<SourceEntry> _sourcesFromJson(Object? raw, String repoId) {
    if (raw is! List) return const <SourceEntry>[];
    final List<SourceEntry> sources = <SourceEntry>[];
    for (final Object? item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final String? name = item['name'] as String?;
      if (name == null || name.trim().isEmpty) continue;
      sources.add(
        SourceEntry(
          id: item['id'] as String? ?? '$repoId-${sources.length + 1}',
          name: name,
          language: item['language'] as String? ?? 'all',
          version: item['version'] as String? ?? 'v1.0.0',
          repoId: repoId,
          kind: _kindFromName(item['kind'] as String?),
          description: item['description'] as String?,
          domain: item['domain'] as String?,
          iconUrl: item['iconUrl'] as String?,
          pluginUrl: item['pluginUrl'] as String?,
          fileHash: item['fileHash'] as String?,
          internalName: item['internalName'] as String?,
          nsfw: item['nsfw'] == true,
          defaultInstalled: item['defaultInstalled'] == true,
          defaultEnabled: item['defaultEnabled'] != false,
          latestVersion: item['latestVersion'] as String?,
          plays: (item['plays'] as num?)?.toInt() ?? 0,
          preview: item['preview'] == true,
          manifest: _manifestFromJson(item['manifest']),
        ),
      );
    }
    return sources;
  }

  Map<String, dynamic>? _manifestFromJson(Object? raw) {
    if (raw is! Map) return null;
    return <String, dynamic>{
      for (final MapEntry<Object?, Object?> entry in raw.entries)
        '${entry.key}': entry.value,
    };
  }

  SourceKind _kindFromName(String? value) {
    switch (value) {
      case 'manga':
        return SourceKind.manga;
      case 'novel':
        return SourceKind.novel;
      case 'streaming':
      default:
        return SourceKind.streaming;
    }
  }

  /// Three deterministic local sample sources so the preview screens can be
  /// exercised after a repository is added. They never execute remote code.
  List<SourceEntry> _previewSources(String repoId, SourceKind kind) {
    final String label = switch (kind) {
      SourceKind.streaming => 'Streaming',
      SourceKind.manga => 'Manga',
      SourceKind.novel => 'Novel',
    };
    return <SourceEntry>[
      for (int index = 1; index <= 3; index++)
        SourceEntry(
          id: '$repoId-preview-$index',
          name: 'Sample $label Source $index',
          language: kind == SourceKind.novel ? 'English' : 'en',
          version: 'v1.0.0',
          repoId: repoId,
          kind: kind,
          description: 'Local preview · no remote code',
          preview: true,
          plays: index == 1 ? 3 : 0,
        ),
    ];
  }

  SourceRepo addCustomRepo(
    String ecosystemId, {
    required String url,
    required SourceKind kind,
  }) {
    final String name = _repoNameFromUrl(url);
    final String id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    final SourceRepo repo = SourceRepo(
      id: id,
      name: name,
      author: 'Local',
      url: url.trim(),
      sources: _previewSources(id, kind),
      defaultInstalled: false,
      isCustom: true,
      previewKind: kind,
    );
    _writeCustomRepos(
      ecosystemId,
      <SourceRepo>[...customRepos(ecosystemId), repo],
    );
    return repo;
  }

  // -------------------------------------------------------------------------
  // MOVEXA providers onboarding
  // -------------------------------------------------------------------------

  static const String _movexaOnboardedKey = 'sources.movexa.onboarded';
  static bool _movexaOnboardingInProgress = false;

  /// Test seam: replaces the manifest fetch for the official MOVEXA providers
  /// repository so widget tests never touch the network.
  @visibleForTesting
  static RemoteRepoLoader? debugOfficialRepoLoader;

  /// Adds the official MOVEXA providers repository on first run.
  ///
  /// Only the manifest is fetched here; provider JavaScript is downloaded when
  /// the user installs a source. The attempt is silent and retried on the next
  /// launch if the device is offline or the repository is unreachable.
  Future<bool> ensureOfficialMovexaRepo() async {
    final RemoteRepoLoader? injected = debugOfficialRepoLoader;
    if (!SourceHost.supported && injected == null) return false;
    if (settings.getPref<bool>(_movexaOnboardedKey, false)) return false;
    final List<SourceRepo> existing = customRepos('movexa');
    final bool present = existing.any(
      (SourceRepo repo) => (repo.url ?? '').trim() == kMovexaOfficialRepoUrl,
    );
    if (present) {
      settings.setPrefBool(_movexaOnboardedKey, true);
      return false;
    }
    if (_movexaOnboardingInProgress) return false;
    _movexaOnboardingInProgress = true;
    try {
      final RemoteRepoDraft draft =
          await (injected ?? SourceRepoFetcher.load)(kMovexaOfficialRepoUrl);
      if (settings.getPref<bool>(_movexaOnboardedKey, false)) return false;
      final List<SourceRepo> current = customRepos('movexa');
      final bool already = current.any(
        (SourceRepo repo) => (repo.url ?? '').trim() == kMovexaOfficialRepoUrl,
      );
      if (!already) {
        addRemoteRepo(
          'movexa',
          url: kMovexaOfficialRepoUrl,
          kind: SourceKind.streaming,
          draft: draft,
        );
      }
      settings.setPrefBool(_movexaOnboardedKey, true);
      revision.value++;
      return !already;
    } catch (_) {
      // Offline or a bad manifest: try again on the next launch.
      return false;
    } finally {
      _movexaOnboardingInProgress = false;
    }
  }

  /// Stores a repository whose real source list came from [RemoteRepoDraft].
  ///
  /// The extension URL/checksum are kept with each source. The binary itself
  /// is downloaded only when the user installs that source.
  SourceRepo addRemoteRepo(
    String ecosystemId, {
    required String url,
    required SourceKind kind,
    required RemoteRepoDraft draft,
  }) {
    final String id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    final List<SourceEntry> sources = <SourceEntry>[
      for (int index = 0; index < draft.sources.length; index++)
        _sourceFromDraft(
          repoId: id,
          draft: draft.sources[index],
          index: index,
          kind: kind,
        ),
    ];
    final SourceRepo repo = SourceRepo(
      id: id,
      name: draft.name,
      author: draft.author,
      url: url.trim(),
      sources: sources,
      defaultInstalled: false,
      isCustom: true,
      previewKind: kind,
    );
    _writeCustomRepos(
      ecosystemId,
      <SourceRepo>[...customRepos(ecosystemId), repo],
    );
    return repo;
  }

  SourceEntry _sourceFromDraft({
    required String repoId,
    required RemoteSourceDraft draft,
    required int index,
    required SourceKind kind,
  }) {
    return SourceEntry(
      id: '$repoId-${index + 1}',
      name: draft.name,
      language: draft.language,
      version: draft.version,
      repoId: repoId,
      kind: draft.kind ?? kind,
      description: draft.description,
      domain: draft.domain,
      iconUrl: draft.iconUrl,
      pluginUrl: draft.pluginUrl,
      fileHash: draft.fileHash,
      internalName: draft.internalName,
      nsfw: draft.nsfw,
      preview: false,
      manifest: draft.manifest,
    );
  }

  void updateCustomRepoUrl(
    String ecosystemId,
    SourceRepo repo,
    String url,
  ) {
    final List<SourceRepo> current = customRepos(ecosystemId).toList();
    final int index = current.indexWhere(
      (SourceRepo item) => item.id == repo.id,
    );
    if (index < 0) return;
    final SourceRepo updated = SourceRepo(
      id: repo.id,
      name: _repoNameFromUrl(url),
      author: repo.author,
      url: url.trim(),
      sources: repo.sources,
      defaultInstalled: repo.defaultInstalled,
      isCustom: true,
      previewKind: repo.previewKind,
    );
    current[index] = updated;
    _writeCustomRepos(ecosystemId, current);
  }

  bool repoHomeRows(SourceRepo repo) {
    return settings.getPref<bool>(
      'sources.repo.${repo.id}.homeRows',
      true,
    );
  }

  void setRepoHomeRows(SourceRepo repo, bool value) {
    settings.setPrefBool('sources.repo.${repo.id}.homeRows', value);
  }

  String _repoNameFromUrl(String url) {
    final Uri? uri = Uri.tryParse(url.trim());
    final String host = uri?.host.replaceFirst('www.', '') ?? '';
    if (host.isNotEmpty) return host;
    return 'Local repository';
  }

  int customRepoCount(String ecosystemId) => customRepos(ecosystemId).length;

  void moveCustomRepo(String ecosystemId, SourceRepo repo, int delta) {
    final List<SourceRepo> current = customRepos(ecosystemId).toList();
    final int index = current.indexWhere(
      (SourceRepo item) => item.id == repo.id,
    );
    final int target = index + delta;
    if (index < 0 || target < 0 || target >= current.length) return;
    final SourceRepo item = current.removeAt(index);
    current.insert(target, item);
    _writeCustomRepos(ecosystemId, current);
  }

  void removeCustomRepo(String ecosystemId, SourceRepo repo) {
    final List<SourceRepo> current = customRepos(ecosystemId)
        .where((SourceRepo item) => item.id != repo.id)
        .toList();
    _writeCustomRepos(ecosystemId, current);
  }

  void _writeCustomRepos(String ecosystemId, List<SourceRepo> repos) {
    final List<Map<String, Object?>> payload = <Map<String, Object?>>[
      for (final SourceRepo existing in repos)
        <String, Object?>{
          'id': existing.id,
          'name': existing.name,
          'author': existing.author,
          'url': existing.url,
          'kind': existing.previewKind.name,
          'sources': <Map<String, Object?>>[
            for (final SourceEntry source in existing.sources)
              _sourceToJson(source),
          ],
        },
    ];
    settings.setPrefString('sources.custom.$ecosystemId', jsonEncode(payload));
  }

  Map<String, Object?> _sourceToJson(SourceEntry source) {
    return <String, Object?>{
      'id': source.id,
      'name': source.name,
      'language': source.language,
      'version': source.version,
      'kind': source.kind.name,
      'nsfw': source.nsfw,
      'defaultInstalled': source.defaultInstalled,
      'defaultEnabled': source.defaultEnabled,
      'plays': source.plays,
      'preview': source.preview,
      if (source.description != null) 'description': source.description,
      if (source.domain != null) 'domain': source.domain,
      if (source.iconUrl != null) 'iconUrl': source.iconUrl,
      if (source.pluginUrl != null) 'pluginUrl': source.pluginUrl,
      if (source.fileHash != null) 'fileHash': source.fileHash,
      if (source.internalName != null) 'internalName': source.internalName,
      if (source.latestVersion != null) 'latestVersion': source.latestVersion,
      if (source.manifest != null) 'manifest': source.manifest,
    };
  }
}
