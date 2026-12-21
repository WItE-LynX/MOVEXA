import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/page_scaffold.dart';
import 'extension_host.dart';
import 'source_browse_screen.dart';
import 'source_host.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_network.dart';
import 'source_widgets.dart';

/// S17-S22 - one ecosystem source manager.
///
/// The page starts with no repositories. Adding one fetches its metadata
/// manifest so the real source list can be browsed and installed. A CloudStream
/// source with a `.cs3` URL is downloaded and loaded by the native host.
class EcosystemSourcesScreen extends StatefulWidget {
  const EcosystemSourcesScreen({super.key, required this.ecosystemId});

  final String ecosystemId;

  @override
  State<EcosystemSourcesScreen> createState() => _EcosystemSourcesScreenState();
}

class _EcosystemSourcesScreenState extends State<EcosystemSourcesScreen> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _collapsed = <String>{};
  final Set<String> _showAllRepos = <String>{};
  final Map<String, RemoteRepoDraft> _repoDraftCache =
      <String, RemoteRepoDraft>{};
  static const int _visibleSourceCap = 24;
  late SourceLibrary _library;
  bool _installedTab = true;
  String _query = '';
  SourceKind? _kind;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  SourceEcosystem get _ecosystem => _library.ecosystemById(widget.ecosystemId);

  String _languageName(String code) {
    final String value = code.trim().toLowerCase();
    switch (value) {
      case 'en':
        return 'English';
      case 'hi':
        return 'Hindi';
      case 'id':
        return 'Indonesian';
      case 'zh':
        return 'Chinese';
      case 'ja':
        return 'Japanese';
      case 'ko':
        return 'Korean';
      case 'all':
        return 'All';
      default:
        return code;
    }
  }

  bool _matchesLanguage(SourceEntry source) {
    final Set<String> selected = _library.ecosystemLanguages(_ecosystem);
    if (selected.isEmpty) return true;
    return selected.contains(_languageName(source.language));
  }

  bool _matchesKind(SourceEntry source) {
    return _kind == null || source.kind == _kind;
  }

  bool _matchesQuery(SourceEntry source, SourceRepo repo) {
    final String query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    return source.name.toLowerCase().contains(query) ||
        (source.description ?? '').toLowerCase().contains(query) ||
        source.language.toLowerCase().contains(query) ||
        repo.name.toLowerCase().contains(query);
  }

  List<_RepoGroup> _groups({required bool installedOnly}) {
    final List<_RepoGroup> groups = <_RepoGroup>[];
    final String query = _query.trim().toLowerCase();
    for (final SourceRepo repo in _library.reposFor(_ecosystem)) {
      final bool repoMatches = query.isNotEmpty &&
          (repo.name.toLowerCase().contains(query) ||
              repo.author.toLowerCase().contains(query));
      final List<SourceEntry> sources = repo.sources
          .where((SourceEntry source) =>
              (!installedOnly || _library.sourceInstalled(source)) &&
              _matchesKind(source) &&
              _matchesLanguage(source) &&
              (repoMatches || _matchesQuery(source, repo)))
          .toList(growable: false);
      if (sources.isEmpty && !(repoMatches && !installedOnly)) continue;
      final bool showAll = _showAllRepos.contains(repo.id);
      final List<SourceEntry> visible =
          sources.length > _visibleSourceCap && !showAll
              ? sources.take(_visibleSourceCap).toList(growable: false)
              : sources;
      groups.add(
        _RepoGroup(
          repo: repo,
          sources: visible,
          totalSources: sources.length,
          onShowAll: () => setState(() => _showAllRepos.add(repo.id)),
        ),
      );
    }
    return groups;
  }

  Future<void> _addRepository() async {
    SourceKind kind = _ecosystem.defaultKind;
    if (_ecosystem.supportsKinds) {
      final SourceKind? picked = await showAppSheet<SourceKind>(
        context,
        title: 'Add repository',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final SourceKind option in SourceKind.values)
              ListTile(
                key: ValueKey<String>('add-repo-kind-${option.name}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  switch (option) {
                    SourceKind.streaming => Icons.play_circle_outline_rounded,
                    SourceKind.manga => Icons.menu_book_rounded,
                    SourceKind.novel => Icons.auto_stories_rounded,
                  },
                ),
                title: Text(
                  switch (option) {
                    SourceKind.streaming => 'Anime',
                    SourceKind.manga => 'Manga',
                    SourceKind.novel => 'Novel',
                  },
                  style: AppText.rowTitle,
                ),
                onTap: () => Navigator.of(context).pop(option),
              ),
            const SizedBox(height: AppSpacing.x4),
          ],
        ),
      );
      if (picked == null || !mounted) return;
      kind = picked;
    }
    await _promptRepositoryUrl(kind);
  }

  Future<void> _promptRepositoryUrl(SourceKind kind) async {
    final String kindLabel = switch (kind) {
      SourceKind.streaming => 'Anime',
      SourceKind.manga => 'Manga',
      SourceKind.novel => 'Novel',
    };
    final String title = _ecosystem.supportsKinds
        ? 'Add $kindLabel repository'
        : (_ecosystem.repoDialogTitle ?? 'Add ${_ecosystem.name} repo');
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool seen = settings.getPref<bool>(
      'sources.repoDisclaimerSeen',
      false,
    );
    settings.setPrefBool('sources.repoDisclaimerSeen', true);
    final String? url = await showSourceRepoDialog(
      context,
      title: title,
      message: _ecosystem.repoDialogMessage ??
          'Paste a repository URL. Its source list is fetched for this '
              'device; extension files are only downloaded when you install '
              'a source.',
      hint: _ecosystem.repoHint,
      initialValue: _ecosystem.officialRepoUrl,
      showDisclaimer: !seen,
    );
    if (url == null || !mounted) return;
    await _importRepository(url: url, kind: kind);
  }

  Future<void> _importRepository({
    required String url,
    required SourceKind kind,
  }) async {
    final String normalized = url.trim();
    final bool duplicate = _library.customRepos(_ecosystem.id).any(
          (SourceRepo repo) => repo.url?.trim() == normalized,
        );
    if (duplicate) {
      _toast('This repository is already added.');
      return;
    }
    _showImportProgress();
    try {
      final RemoteRepoDraft draft = await SourceRepoFetcher.load(normalized);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final SourceRepo repo = _library.addRemoteRepo(
        _ecosystem.id,
        url: normalized,
        kind: kind,
        draft: draft,
      );
      setState(() => _installedTab = false);
      _toast('${repo.name} added · ${repo.sources.length} sources');
    } on RemoteRepoException catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await _showImportError(error.message);
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await _showImportError(
        'The repository could not be read. Check the URL and try again.',
      );
    }
  }

  void _showImportProgress() {
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          final AppPalette palette = AppPalette.of(dialogContext);
          return PopScope(
            canPop: false,
            child: Dialog(
              backgroundColor: palette.surface,
              surfaceTintColor: AppColors.transparent,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 48, vertical: 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.dialog),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Fetching repository sources…',
                        style: AppText.body.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showImportError(String message) {
    final AppPalette palette = AppPalette.of(context);
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Could not add repository', style: AppText.title),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  message,
                  style: AppText.body.copyWith(height: 1.45),
                ),
                const SizedBox(height: AppSpacing.x5),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toast(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      // An install runs several quick steps (lookup, download, result). Each
      // toast replaces the previous one instead of queueing stale progress
      // messages that would hide the final result for seconds.
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool get _isMihon => widget.ecosystemId == 'mihon';
  bool get _isAniyomi => widget.ecosystemId == 'aniyomi';
  bool get _isMovexa => widget.ecosystemId == 'movexa';

  /// Mihon and Aniyomi both publish executable `.apk` extensions.
  bool get _isExtensionApk => _isMihon || _isAniyomi;

  /// Ecosystems whose rows advertise a downloadable file that a host runs.
  bool get _isExecutableEcosystem =>
      _isExtensionApk ||
      widget.ecosystemId == 'cloudstream' ||
      widget.ecosystemId == 'lnreader' ||
      widget.ecosystemId == 'mangayomi' ||
      _isMovexa;

  Future<void> _install(SourceEntry source) async {
    final bool executableEcosystem = _isExecutableEcosystem;
    String? pluginUrl = source.pluginUrl;
    String? fileHash = source.fileHash;
    Map<String, dynamic>? manifest = source.manifest;
    SourceKind kind = source.kind;
    String? lookupError;
    if (executableEcosystem && !source.preview) {
      _toast('Looking up ${source.name} in its repository…');
      // Always prefer the URL that belongs to the manifest revision loaded
      // now. Repositories rotate release assets, and older builds could also
      // store a relative path that is not downloadable on its own.
      final ({RemoteSourceDraft? draft, String? error}) lookup =
          await _remoteDraftFor(source);
      lookupError = lookup.error;
      final RemoteSourceDraft? draft = lookup.draft;
      if (draft != null) {
        pluginUrl = draft.pluginUrl;
        // Use the checksum that belongs to the URL just fetched; the stored
        // source entry may come from an older manifest revision.
        fileHash = draft.fileHash;
        manifest = draft.manifest ?? manifest;
        kind = draft.kind ?? kind;
      }
    }
    if (!mounted) return;
    final bool hasFile = pluginUrl != null && pluginUrl.isNotEmpty;
    final bool executable =
        executableEcosystem && hasFile && SourceHost.supported;
    if (!executable) {
      if (executableEcosystem && !source.preview) {
        if (!hasFile) {
          _toast(
            lookupError != null
                ? 'Could not install ${source.name}: $lookupError'
                : 'Could not install ${source.name}: its repository did not '
                    'publish ${_isMovexa ? 'a provider' : 'an extension'} '
                    'file. Refresh the repository and try again.',
          );
          return;
        }
        _toast(
          _isMovexa
              ? 'Could not install ${source.name}: the MOVEXA provider '
                  'runtime runs on Android only.'
              : 'Could not install ${source.name}: extensions run on '
                  'Android only.',
        );
        return;
      }
      _library.setSourceInstalled(source, true);
      _toast(
        source.preview
            ? 'Installed ${source.name} · local preview'
            : 'Installed ${source.name}',
      );
      return;
    }
    _toast('Downloading ${source.name}…');
    try {
      final List<ExtensionProvider> providers = await SourceHost.install(
        url: pluginUrl,
        sha256: fileHash,
        name: source.internalName ?? source.name,
        ecosystemId: widget.ecosystemId,
        manifest: manifest,
        kind: kind,
      );
      if (!mounted) return;
      if (providers.isEmpty) {
        _toast('${source.name} did not register a provider');
        return;
      }
      final ExtensionProvider provider = providers.first;
      _library
        ..recordExtensionInstall(
          source,
          provider: provider.name,
          path: provider.pluginPath,
        )
        ..setSourceInstalled(source, true);
      setState(() {});
      _toast(
        _isMihon
            ? 'Installed ${source.name} · Mihon source ready'
            : _isAniyomi
                ? 'Installed ${source.name} · Aniyomi source ready'
                : _isMovexa
                    ? 'Installed ${source.name} · JavaScript provider ready'
                    : widget.ecosystemId == 'lnreader'
                        ? 'Installed ${source.name} · LNReader novel source ready'
                        : widget.ecosystemId == 'mangayomi'
                            ? 'Installed ${source.name} · Mangayomi source ready'
                            : 'Installed ${source.name} · '
                                '${providers.length} provider'
                                '${providers.length == 1 ? '' : 's'}',
      );
    } catch (error) {
      if (!mounted) return;
      final String detail = '$error';
      final bool checksum = detail.toLowerCase().contains('checksum');
      _toast(
        'Could not install ${source.name}: $detail'
        '${checksum ? ' Refresh the repository and try again.' : ''}',
      );
    }
  }

  /// Re-reads the repository manifest so Install downloads the URL and
  /// checksum that belong to the current manifest revision. A cached draft
  /// without a matching row is refreshed once instead of silently falling
  /// back to a stale URL, and a failed refresh reports why.
  Future<({RemoteSourceDraft? draft, String? error})> _remoteDraftFor(
    SourceEntry source,
  ) async {
    final SourceRepo? repo = _library.repoById(source.repoId);
    final String? repoUrl = repo?.url;
    if (repoUrl == null || repoUrl.isEmpty) {
      return (draft: null, error: null);
    }
    final RemoteRepoDraft? cached = _repoDraftCache[repoUrl];
    if (cached != null) {
      final RemoteSourceDraft? match = _matchDraft(cached, source);
      if (match != null) return (draft: match, error: null);
    }
    try {
      final RemoteRepoDraft fresh = await SourceRepoFetcher.load(repoUrl);
      _repoDraftCache[repoUrl] = fresh;
      return (draft: _matchDraft(fresh, source), error: null);
    } on RemoteRepoException catch (error) {
      return (draft: null, error: error.message);
    } catch (_) {
      return (
        draft: null,
        error: 'the repository could not be refreshed. Check the connection '
            'and try again.',
      );
    }
  }

  RemoteSourceDraft? _matchDraft(RemoteRepoDraft draft, SourceEntry source) {
    RemoteSourceDraft? byName;
    final String wantedUrl = source.pluginUrl ?? '';
    final String? wantedId = source.internalName;
    final String? wantedManifestId = source.manifest?['id']?.toString();
    for (final RemoteSourceDraft candidate in draft.sources) {
      if ((candidate.pluginUrl ?? '').isEmpty) continue;
      // URL first: it survives renamed rows, internal names and revisions.
      if (wantedUrl.isNotEmpty && candidate.pluginUrl == wantedUrl) {
        return candidate;
      }
      if (wantedId != null &&
          wantedId.isNotEmpty &&
          candidate.internalName != null &&
          candidate.internalName!.toLowerCase() == wantedId.toLowerCase()) {
        return candidate;
      }
      // Persisted rows from older builds may not have kept internalName, but
      // the manifest id (LNReader plugin id / Mangayomi numeric source id) is
      // stable across repository revisions.
      final String? candidateManifestId =
          candidate.manifest?['id']?.toString();
      if (wantedManifestId != null &&
          wantedManifestId.isNotEmpty &&
          candidateManifestId == wantedManifestId &&
          (candidate.kind == null || candidate.kind == source.kind)) {
        return candidate;
      }
      if (candidate.name.toLowerCase() == source.name.toLowerCase()) {
        byName ??= candidate;
      }
    }
    return byName;
  }

  Future<void> _uninstall(SourceEntry source) async {
    final String? path = _library.extensionPath(source);
    if (path != null && SourceHost.supported) {
      try {
        await SourceHost.uninstall(path);
      } catch (_) {
        // The file may already be gone; clearing local state is enough.
      }
    }
    if (!mounted) return;
    _library
      ..clearExtensionInstall(source)
      ..setSourceInstalled(source, false);
    setState(() {});
    _toast('Uninstalled ${source.name}');
  }

  void _update(SourceEntry source) {
    _library.updateSource(source);
    _toast('Updated ${source.name} to ${source.latestVersion}');
  }

  void _openSource(SourceEntry source, SourceRepo repo) {
    final bool installed = _library.sourceInstalled(source);
    final bool needsDownload = (_library.extensionPath(source) ?? '').isEmpty;
    // Older builds marked reading extensions installed without downloading
    // their file. Tapping the row now finishes that download instead of only
    // opening a details sheet that could never run.
    if (installed && needsDownload && _isExecutableEcosystem) {
      unawaited(_install(source));
      return;
    }
    final String? installedPath = _library.extensionPath(source);
    if (installed && installedPath != null && installedPath.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SourceBrowseScreen(source: source),
        ),
      );
      return;
    }
    showSourceDetailsDialog(
      context,
      source: source,
      repo: repo,
    );
  }

  Future<void> _showRepoInfo(SourceRepo repo) {
    final AppPalette palette = AppPalette.of(context);
    final int installed = repo.sources
        .where((SourceEntry source) => _library.sourceInstalled(source))
        .length;
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: palette.surface,
          surfaceTintColor: AppColors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.dialog),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(repo.name, style: AppText.title),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    repo.isCustom ? 'Added by you' : 'Built-in repository',
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _RepoInfoLine(label: 'Author', value: repo.author),
                  _RepoInfoLine(
                    label: 'Sources',
                    value: '${repo.sources.length}',
                  ),
                  _RepoInfoLine(
                    label: 'Installed',
                    value: '$installed of ${repo.sources.length}',
                  ),
                  if (repo.url != null)
                    _RepoInfoLine(label: 'URL', value: repo.url!),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    _isExecutableEcosystem
                        ? 'Repository source lists are fetched from this URL. '
                            'Extension code is downloaded only when you '
                            'install a source and runs locally on this device.'
                        : 'This build stores repository URLs locally. It does '
                            'not fetch repository contents or execute remote '
                            'code.',
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _removeRepo(SourceRepo repo) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Remove repository?',
      message: '${repo.name} and its local preview sources are removed from '
          'this device. Installed sources from this repository are removed too.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    for (final SourceEntry source in repo.sources) {
      final String? path = _library.extensionPath(source);
      if (path != null && path.isNotEmpty && SourceHost.supported) {
        try {
          await SourceHost.uninstall(path);
        } catch (_) {
          // The file may already be gone; clearing local state is enough.
        }
      }
      _library
        ..clearExtensionInstall(source)
        ..setSourceInstalled(source, false);
    }
    final String? repoUrl = repo.url;
    if (repoUrl != null) {
      _repoDraftCache.remove(repoUrl);
      _showAllRepos.remove(repo.id);
    }
    _library.removeCustomRepo(_ecosystem.id, repo);
    if (!mounted) return;
    setState(() {});
    _toast('Repository removed');
  }

  void _toggleRepo(String id) {
    setState(() {
      if (!_collapsed.remove(id)) _collapsed.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<_RepoGroup> groups = _groups(installedOnly: _installedTab);
    final bool hasAnyRepo = _library.reposFor(_ecosystem).isNotEmpty;

    return AppPageScaffold(
      title:
          _ecosystem.builtIn ? '${_ecosystem.name} providers' : _ecosystem.name,
      actions: <Widget>[
        if (_ecosystem.showLanguageButton)
          IconButton(
            key: const ValueKey<String>('source-language-button'),
            tooltip: 'Filter by language',
            onPressed: _pickLanguages,
            icon: const Icon(Icons.public_rounded),
          ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey<String>('source-add-repo'),
        onPressed: _addRepository,
        icon: const Icon(Icons.add_rounded),
        label: Text(_ecosystem.addRepoLabel ?? 'Add repository'),
      ),
      bodyKey: const ValueKey<String>('ecosystem-scroll'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x1,
          AppSpacing.pageInset,
          AppSpacing.x9,
        ),
        children: <Widget>[
          SourceUnderlineTabs(
            installedSelected: _installedTab,
            onChanged: (bool value) => setState(() => _installedTab = value),
          ),
          const SizedBox(height: AppSpacing.x3),
          SourceSearchField(
            controller: _search,
            hint: _ecosystem.searchHint,
            onChanged: (String value) => setState(() => _query = value),
          ),
          if (_ecosystem.supportsKinds) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            SourceKindChips(
              selected: _kind,
              onChanged: (SourceKind? value) => setState(() => _kind = value),
            ),
          ],
          const SizedBox(height: AppSpacing.x4),
          if (groups.isEmpty)
            _emptyState(hasAnyRepo: hasAnyRepo)
          else
            for (final _RepoGroup group in groups) ...<Widget>[
              _RepoCard(
                repo: group.repo,
                sources: group.sources,
                totalSources: group.totalSources,
                onShowAll: group.onShowAll,
                installedTab: _installedTab,
                collapsed: _collapsed.contains(group.repo.id),
                library: _library,
                ecosystem: _ecosystem,
                onToggle: () => _toggleRepo(group.repo.id),
                onInfo: () => _showRepoInfo(group.repo),
                onRemove: () => _removeRepo(group.repo),
                onInstall: _install,
                onUninstall: _uninstall,
                onUpdate: _update,
                onPrefs: (SourceEntry source) => showSourcePrefsSheet(
                  context,
                  library: _library,
                  source: source,
                ),
                onOpen: (SourceEntry source) => _openSource(source, group.repo),
                onPin: _togglePin,
              ),
              const SizedBox(height: AppSpacing.x2),
            ],
          const SizedBox(height: AppSpacing.x3),
          Text(
            _ecosystem.builtIn
                ? 'MOVEXA providers are built in and use local metadata.'
                : _ecosystem.id == 'movexa'
                    ? 'MOVEXA providers are JavaScript files downloaded and run '
                        'locally in a sandboxed QuickJS runtime when you '
                        'install a source.'
                    : _ecosystem.id == 'cloudstream'
                        ? 'CloudStream extensions are downloaded and run '
                            'locally inside MOVEXA when you install a source.'
                        : _ecosystem.id == 'aniyomi'
                        ? 'Aniyomi anime extensions are downloaded and run '
                            'locally inside MOVEXA. Tap an installed source '
                            'once to finish its download.'
                        : _ecosystem.id == 'mihon'
                            ? 'Mihon manga extensions are downloaded and run '
                                'locally inside MOVEXA. Tap an installed source '
                                'once to finish its download.'
                            : _ecosystem.id == 'lnreader'
                                ? 'Repository metadata is fetched to list sources. '
                                    'Installed LNReader plugins run in a bundled '
                                    'JavaScript runtime and feed MOVEXA\'s reader.'
                                : 'Repository metadata is fetched to list sources.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(
              color: palette.textTertiary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState({required bool hasAnyRepo}) {
    final bool searching = _query.trim().isNotEmpty ||
        _kind != null ||
        _library.ecosystemLanguages(_ecosystem).isNotEmpty;
    if (searching) {
      return SourceEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matches',
        message: 'Try a different search, kind or language filter.',
        actionLabel: 'Clear filters',
        onAction: () {
          _search.clear();
          setState(() {
            _query = '';
            _kind = null;
            _library.setEcosystemLanguages(_ecosystem, <String>{});
          });
        },
      );
    }
    if (_installedTab) {
      return SourceEmptyState(
        icon: Icons.extension_off_rounded,
        title: 'No installed sources',
        message: hasAnyRepo
            ? 'Open Repositories and install a source to see it here.'
            : 'Add a repository first, then install a source.',
        actionLabel: hasAnyRepo ? 'Browse repositories' : 'Add repository',
        onAction: () {
          if (hasAnyRepo) {
            setState(() => _installedTab = false);
          } else {
            _addRepository();
          }
        },
      );
    }
    return SourceEmptyState(
      icon: Icons.inventory_2_outlined,
      title: 'No repositories added yet',
      message:
          'Add one to browse its sources. Only repository metadata is fetched.',
      actionLabel: _ecosystem.addRepoLabel ?? 'Add repository',
      onAction: _addRepository,
    );
  }

  Future<void> _pickLanguages() async {
    final Set<String>? selected = await showSourceLanguageSheet(
      context,
      selected: _library.ecosystemLanguages(_ecosystem),
    );
    if (selected == null || !mounted) return;
    _library.setEcosystemLanguages(_ecosystem, selected);
    setState(() {});
  }

  void _togglePin(SourceEntry source) {
    final bool pinned = !_library.sourcePinned(source);
    setState(() => _library.setSourcePinned(source, pinned));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            pinned ? 'Pinned ${source.name}' : 'Unpinned ${source.name}',
          ),
          duration: const Duration(milliseconds: 1200),
        ),
      );
  }
}

class _RepoGroup {
  const _RepoGroup({
    required this.repo,
    required this.sources,
    required this.totalSources,
    required this.onShowAll,
  });

  final SourceRepo repo;
  final List<SourceEntry> sources;
  final int totalSources;
  final VoidCallback onShowAll;
}

class _RepoCard extends StatelessWidget {
  const _RepoCard({
    required this.repo,
    required this.sources,
    required this.totalSources,
    required this.onShowAll,
    required this.installedTab,
    required this.collapsed,
    required this.library,
    required this.ecosystem,
    required this.onToggle,
    required this.onInfo,
    required this.onRemove,
    required this.onInstall,
    required this.onUninstall,
    required this.onUpdate,
    required this.onPrefs,
    required this.onOpen,
    required this.onPin,
  });

  final SourceRepo repo;
  final List<SourceEntry> sources;
  final int totalSources;
  final VoidCallback onShowAll;
  final bool installedTab;
  final bool collapsed;
  final SourceLibrary library;
  final SourceEcosystem ecosystem;
  final VoidCallback onToggle;
  final VoidCallback onInfo;
  final VoidCallback onRemove;
  final ValueChanged<SourceEntry> onInstall;
  final ValueChanged<SourceEntry> onUninstall;
  final ValueChanged<SourceEntry> onUpdate;
  final ValueChanged<SourceEntry> onPrefs;
  final ValueChanged<SourceEntry> onOpen;
  final ValueChanged<SourceEntry> onPin;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int installed = repo.sources
        .where((SourceEntry source) => library.sourceInstalled(source))
        .length;
    final int updates = repo.sources
        .where((SourceEntry source) => library.sourceHasUpdate(source))
        .length;
    final String subtitle = installedTab
        ? '$installed installed'
        : '${repo.isCustom ? '$installed of ${repo.sources.length} installed · ' : ''}'
            '${repo.author}';
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          InkWell(
            key: ValueKey<String>('repo-toggle-${repo.id}'),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x3,
                AppSpacing.x2,
                AppSpacing.x3,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    collapsed
                        ? Icons.chevron_right_rounded
                        : Icons.expand_more_rounded,
                    size: 22,
                    color: palette.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          repo.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (updates > 0) ...<Widget>[
                    SourcePill(
                      label: '$updates ${updates == 1 ? 'update' : 'updates'}',
                    ),
                    const SizedBox(width: AppSpacing.x1),
                  ],
                  PopupMenuButton<String>(
                    key: ValueKey<String>('repo-menu-${repo.id}'),
                    tooltip: 'Repository options',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: palette.textTertiary,
                    ),
                    onSelected: (String value) {
                      if (value == 'info') onInfo();
                      if (value == 'remove') onRemove();
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<String>>[
                      const PopupMenuItem<String>(
                        value: 'info',
                        child: Text('Repository info'),
                      ),
                      if (repo.isCustom)
                        const PopupMenuItem<String>(
                          value: 'remove',
                          child: Text('Remove repository'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!collapsed)
            for (int index = 0; index < sources.length; index++) ...<Widget>[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 66,
                  endIndent: AppSpacing.x4,
                  color: palette.divider,
                ),
              _SourceRow(
                source: sources[index],
                repo: repo,
                installedTab: installedTab,
                library: library,
                ecosystem: ecosystem,
                onInstall: onInstall,
                onUninstall: onUninstall,
                onUpdate: onUpdate,
                onPrefs: onPrefs,
                onOpen: onOpen,
                onPin: onPin,
              ),
            ],
          if (!collapsed && totalSources > sources.length)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.x2),
                child: TextButton(
                  key: ValueKey<String>('repo-show-all-${repo.id}'),
                  onPressed: onShowAll,
                  child: Text(
                    'Show all $totalSources sources',
                    style: AppText.caption.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          if (!collapsed && sources.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x1,
                AppSpacing.x4,
                AppSpacing.x4,
              ),
              child: Text(
                'Repository saved. Source discovery is unavailable in this '
                'local build.',
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.repo,
    required this.installedTab,
    required this.library,
    required this.ecosystem,
    required this.onInstall,
    required this.onUninstall,
    required this.onUpdate,
    required this.onPrefs,
    required this.onOpen,
    required this.onPin,
  });

  final SourceEntry source;
  final SourceRepo repo;
  final bool installedTab;
  final SourceLibrary library;
  final SourceEcosystem ecosystem;
  final ValueChanged<SourceEntry> onInstall;
  final ValueChanged<SourceEntry> onUninstall;
  final ValueChanged<SourceEntry> onUpdate;
  final ValueChanged<SourceEntry> onPrefs;
  final ValueChanged<SourceEntry> onOpen;
  final ValueChanged<SourceEntry> onPin;

  String get _language => switch (source.language.toLowerCase()) {
        'en' => 'English',
        'hi' => 'Hindi',
        'id' => 'Indonesian',
        'zh' => 'Chinese',
        'all' => 'all',
        _ => source.language,
      };

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool installed = library.sourceInstalled(source);
    final bool hasUpdate = library.sourceHasUpdate(source);
    final bool pinned = library.sourcePinned(source);
    final String subtitle = installedTab
        ? '${repo.name} · ${source.version}'
        : '$_language · ${source.description ?? source.version}';
    final bool needsSetup = installed &&
        (ecosystem.id == 'cloudstream' ||
            ecosystem.id == 'mihon' ||
            ecosystem.id == 'aniyomi' ||
            ecosystem.id == 'movexa') &&
        (library.extensionPath(source) ?? '').isEmpty;
    final List<Widget> iconActions = <Widget>[
      _SourceIconAction(
        key: ValueKey<String>('source-pin-${source.id}'),
        icon: pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
        tooltip: pinned ? 'Unpin source' : 'Pin source',
        onPressed: () => onPin(source),
      ),
      _SourceIconAction(
        key: ValueKey<String>('source-filter-${source.id}'),
        icon: Icons.tune_rounded,
        tooltip: 'Source preferences',
        onPressed: () => onPrefs(source),
      ),
      if (ecosystem.showOpen)
        _SourceIconAction(
          key: ValueKey<String>('source-open-${source.id}'),
          icon: Icons.exit_to_app_rounded,
          tooltip: 'Source details',
          onPressed: () => onOpen(source),
        ),
      if (ecosystem.canUninstall)
        _SourceIconAction(
          key: ValueKey<String>('source-delete-${source.id}'),
          icon: Icons.delete_outline_rounded,
          tooltip: 'Uninstall source',
          onPressed: () => onUninstall(source),
        ),
    ];
    return InkWell(
      key: ValueKey<String>('source-row-${source.id}'),
      onTap: installed ? () => onOpen(source) : () => onInstall(source),
      onLongPress: installed ? () => onPin(source) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x3,
          AppSpacing.x2,
          AppSpacing.x3,
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // Installed rows can carry a switch plus four compact icon
            // actions. On phone widths that leaves too little room for the
            // title when everything sits on one line, so the icon actions
            // move under the subtitle and the switch stays trailing.
            final bool inlineActions =
                !installedTab || constraints.maxWidth >= 520;
            return Row(
              crossAxisAlignment: installedTab && !inlineActions
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: <Widget>[
                SourceAvatar(
                  name: source.name,
                  size: 38,
                  icon: source.preview ? Icons.science_outlined : null,
                  iconUrl: source.iconUrl,
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              source.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.rowTitle,
                            ),
                          ),
                          if (source.nsfw) ...<Widget>[
                            const SizedBox(width: AppSpacing.x2),
                            SourcePill(label: 'NSFW', color: palette.danger),
                          ],
                          if (needsSetup) ...<Widget>[
                            const SizedBox(width: AppSpacing.x2),
                            SourcePill(
                              label: 'Setup',
                              color: palette.warning,
                            ),
                          ],
                          if (pinned) ...<Widget>[
                            const SizedBox(width: AppSpacing.x1),
                            Icon(
                              Icons.push_pin_rounded,
                              size: 14,
                              color: palette.accent,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                      if (installedTab &&
                          !inlineActions &&
                          iconActions.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.x1),
                        Wrap(
                          spacing: AppSpacing.x1,
                          runSpacing: AppSpacing.x1,
                          children: iconActions,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.x1),
                if (installedTab) ...<Widget>[
                  if (ecosystem.showToggle)
                    Transform.scale(
                      scale: 0.78,
                      child: Switch(
                        key: ValueKey<String>('source-toggle-${source.id}'),
                        value: library.sourceEnabled(source),
                        onChanged: (bool value) =>
                            library.setSourceEnabled(source, value),
                      ),
                    ),
                  if (inlineActions) ...iconActions,
                ] else
                  _repoAction(installed: installed, hasUpdate: hasUpdate),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _repoAction({required bool installed, required bool hasUpdate}) {
    if (hasUpdate) {
      return SourceActionButton(
        key: ValueKey<String>('source-update-${source.id}'),
        label: 'Update → ${source.latestVersion}',
        onPressed: () => onUpdate(source),
      );
    }
    if (installed) {
      return SourceActionButton(
        key: ValueKey<String>('source-installed-${source.id}'),
        label: ecosystem.installedActionLabel,
        filled: false,
        onPressed: ecosystem.installedActionLabel == 'Uninstall'
            ? () => onUninstall(source)
            : () => onOpen(source),
      );
    }
    return SourceActionButton(
      key: ValueKey<String>('source-install-${source.id}'),
      label: 'Install',
      onPressed: () => onInstall(source),
    );
  }
}

class _SourceIconAction extends StatelessWidget {
  const _SourceIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      icon: Icon(icon, size: 19, color: palette.textTertiary),
    );
  }
}

class _RepoInfoLine extends StatelessWidget {
  const _RepoInfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
          Expanded(child: Text(value, style: AppText.rowSubtitle)),
        ],
      ),
    );
  }
}
