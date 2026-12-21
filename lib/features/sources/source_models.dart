import 'package:flutter/material.dart';

/// The three content shelves a source can serve.
enum SourceKind { streaming, manga, novel }

/// Where an ecosystem appears in the Providers hub.
enum EcosystemGroup { all, streaming, mangaNovel }

/// A single source/extension row.
///
/// These records are local preview data. No endpoint is contacted and no
/// repository is fetched in this build.
class SourceEntry {
  const SourceEntry({
    required this.id,
    required this.name,
    required this.language,
    required this.version,
    required this.repoId,
    required this.kind,
    this.description,
    this.domain,
    this.iconUrl,
    this.pluginUrl,
    this.fileHash,
    this.internalName,
    this.nsfw = false,
    this.defaultInstalled = false,
    this.defaultEnabled = true,
    this.latestVersion,
    this.plays = 0,
    this.preview = false,
    this.manifest,
  });

  final String id;
  final String name;
  final String language;
  final String version;
  final String repoId;
  final SourceKind kind;
  final String? description;
  final String? domain;
  final String? iconUrl;

  /// Extension binary URL from the repository manifest (CloudStream `.cs3`).
  final String? pluginUrl;

  /// Optional repository checksum, e.g. `sha256-...`.
  final String? fileHash;
  final String? internalName;
  final bool nsfw;
  final bool defaultInstalled;
  final bool defaultEnabled;
  final String? latestVersion;
  final int plays;

  /// True for the local sample sources created when the user adds a repository.
  /// They never execute remote code.
  final bool preview;

  /// Normalized repository manifest row for runtimes that need the complete
  /// metadata at install/load time (Mangayomi sources, LNReader plugins).
  final Map<String, dynamic>? manifest;

  String get kindLabel {
    switch (kind) {
      case SourceKind.streaming:
        return 'Streaming';
      case SourceKind.manga:
        return 'Manga';
      case SourceKind.novel:
        return 'Novel';
    }
  }
}

/// A repository group shown in the Repositories tab.
class SourceRepo {
  const SourceRepo({
    required this.id,
    required this.name,
    required this.author,
    required this.sources,
    this.url,
    this.defaultInstalled = false,
    this.isCustom = false,
    this.previewKind = SourceKind.streaming,
  });

  final String id;
  final String name;
  final String author;
  final List<SourceEntry> sources;
  final String? url;
  final bool defaultInstalled;
  final bool isCustom;
  final SourceKind previewKind;
}

/// One provider ecosystem (MOVEXA, CloudStream, Aniyomi, ...).
class SourceEcosystem {
  const SourceEcosystem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.group,
    required this.repos,
    this.builtIn = false,
    this.active = false,
    this.supportsKinds = false,
    this.addonStyle = false,
    this.showToggle = true,
    this.showOpen = false,
    this.showLanguageButton = false,
    this.canUninstall = true,
    this.installedActionLabel = 'Installed',
    this.addRepoLabel,
    this.repoDialogTitle,
    this.repoDialogMessage,
    this.repoHint = 'HTTPS repository URL',
    this.searchHint = 'Search extensions',
    this.sourceNoun = 'source',
    this.defaultKind = SourceKind.streaming,
    this.officialRepoUrl,
  });

  final String id;
  final String name;
  final String description;
  final IconData icon;
  final EcosystemGroup group;
  final List<SourceRepo> repos;
  final bool builtIn;
  final bool active;
  final bool supportsKinds;
  final bool addonStyle;
  final bool showToggle;
  final bool showOpen;
  final bool showLanguageButton;
  final bool canUninstall;
  final String installedActionLabel;
  final String? addRepoLabel;
  final String? repoDialogTitle;
  final String? repoDialogMessage;
  final String repoHint;
  final String searchHint;
  final String sourceNoun;
  final SourceKind defaultKind;

  /// Pre-filled official manifest URL for ecosystems with a known public
  /// repository. The user still reviews it and taps Add.
  final String? officialRepoUrl;

  int get seedSourceCount => repos.fold<int>(
        0,
        (int total, SourceRepo repo) => total + repo.sources.length,
      );
}

/// Health state used by the local Source health preview.
enum SourceHealthState { healthy, dead, timedOut }

class SourceHealthStatus {
  const SourceHealthStatus({required this.state, this.results = 0});

  final SourceHealthState state;
  final int results;
}

// ---------------------------------------------------------------------------
// MOVEXA provider ecosystem
// ---------------------------------------------------------------------------

/// Official MOVEXA JavaScript provider repository manifest.
///
/// The repository ships no built-in provider files of its own; the manifest is
/// added once on first run and providers are downloaded from it when the user
/// installs one. Metadata providers (TMDB/AniList) are not source repositories
/// and live in Settings > Metadata.
const String kMovexaOfficialRepoUrl =
    'https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/'
    'index.json';

const SourceEcosystem _movexa = SourceEcosystem(
  id: 'movexa',
  name: 'MOVEXA',
  description: 'JavaScript providers for MOVEXA',
  icon: Icons.hub_rounded,
  group: EcosystemGroup.streaming,
  repos: <SourceRepo>[],
  showOpen: true,
  addRepoLabel: 'Add MOVEXA repo',
  repoDialogTitle: 'Add MOVEXA repo',
  repoDialogMessage:
      'Paste a MOVEXA providers index.json URL. Its provider list is fetched '
      'from the repository; .js providers are downloaded and run locally in a '
      'sandboxed runtime when you install a source.',
  repoHint: 'index.json URL',
  searchHint: 'Search providers',
  sourceNoun: 'provider',
  officialRepoUrl: kMovexaOfficialRepoUrl,
);

const SourceEcosystem _mangayomi = SourceEcosystem(
  id: 'mangayomi',
  name: 'Mangayomi',
  description: 'Streaming, manga, and novel sources',
  icon: Icons.extension_rounded,
  group: EcosystemGroup.all,
  repos: <SourceRepo>[],
  supportsKinds: true,
  showLanguageButton: true,
  addRepoLabel: 'Add repository',
  repoDialogMessage:
      'Paste a Mangayomi repository index URL (for example anime_index.json, '
      'index.json or novel_index.json). Its source list is fetched; extension '
      'code is downloaded and run locally when you install a source.',
  repoHint: 'index.json URL',
  searchHint: 'Search sources',
);

const SourceEcosystem _stremio = SourceEcosystem(
  id: 'stremio',
  name: 'Stremio',
  description: 'Addon catalogues, links and subtitles',
  icon: Icons.movie_filter_rounded,
  group: EcosystemGroup.streaming,
  repos: <SourceRepo>[],
  addonStyle: true,
  showToggle: false,
  showOpen: false,
  showLanguageButton: false,
  addRepoLabel: 'Add addon',
  searchHint: 'Search addons',
  sourceNoun: 'addon',
);

const SourceEcosystem _cloudStream = SourceEcosystem(
  id: 'cloudstream',
  name: 'CloudStream',
  description: 'CloudStream extensions',
  icon: Icons.extension_rounded,
  group: EcosystemGroup.streaming,
  repos: <SourceRepo>[],
  showOpen: true,
  showLanguageButton: false,
  addRepoLabel: 'Add CloudStream repo',
  repoDialogTitle: 'Add CS repo',
  repoDialogMessage:
      'Paste a CloudStream repo.json URL. Its source list is fetched from the '
      'repository; .cs3 extensions are downloaded and run locally when you '
      'install a source.',
  searchHint: 'Search extensions',
);

const SourceEcosystem _aniyomi = SourceEcosystem(
  id: 'aniyomi',
  name: 'Aniyomi',
  description: 'Aniyomi extensions',
  icon: Icons.play_circle_outline_rounded,
  group: EcosystemGroup.streaming,
  repos: <SourceRepo>[],
  showToggle: false,
  showOpen: true,
  showLanguageButton: true,
  addRepoLabel: 'Add Aniyomi repo',
  repoDialogTitle: 'Add Aniyomi repo',
  repoDialogMessage:
      'Paste the repository index URL (for example index.min.json or '
      'index.pb). Its source list is fetched; extension files are downloaded '
      'and run locally when you install a source.',
  repoHint: 'Repo base URL',
  searchHint: 'Search extensions',
  officialRepoUrl:
      'https://raw.githubusercontent.com/aniyomiorg/aniyomi-extensions/repo/'
      'index.min.json',
);

const SourceEcosystem _mihon = SourceEcosystem(
  id: 'mihon',
  name: 'Mihon',
  description: 'Mihon manga extensions',
  icon: Icons.menu_book_rounded,
  group: EcosystemGroup.mangaNovel,
  repos: <SourceRepo>[],
  showToggle: false,
  showOpen: true,
  showLanguageButton: true,
  addRepoLabel: 'Add Mihon repo',
  repoDialogTitle: 'Add Mihon repo',
  repoDialogMessage:
      'Paste a Mihon repository index URL (for example the Keiyoushi '
      'repo index.pb or index.json). Its extension list is fetched; extension '
      'APKs are downloaded and run locally when you install a source.',
  repoHint: 'index.json URL',
  searchHint: 'Search extensions',
  defaultKind: SourceKind.manga,
  officialRepoUrl:
      'https://raw.githubusercontent.com/keiyoushi/extensions/repo/index.json',
);

const SourceEcosystem _lnReader = SourceEcosystem(
  id: 'lnreader',
  name: 'LNReader',
  description: 'Novel sources',
  icon: Icons.auto_stories_rounded,
  group: EcosystemGroup.mangaNovel,
  repos: <SourceRepo>[],
  showToggle: false,
  showOpen: true,
  showLanguageButton: true,
  installedActionLabel: 'Uninstall',
  addRepoLabel: 'Add repository',
  repoDialogTitle: 'Add LNReader repo',
  repoDialogMessage:
      'Paste an LNReader plugins.min.json URL. Its novel source list is fetched '
      'to browse and install sources; plugin JavaScript is downloaded and run '
      'locally when you install a source.',
  repoHint: 'plugins.min.json URL',
  searchHint: 'Search novel sources',
  sourceNoun: 'novel source',
  defaultKind: SourceKind.novel,
  officialRepoUrl:
      'https://raw.githubusercontent.com/lnreader/lnreader-plugins/plugins/'
      'v3.0.0/.dist/plugins.min.json',
);

/// Every ecosystem shown in the Providers hub.
const List<SourceEcosystem> kSourceEcosystems = <SourceEcosystem>[
  _mangayomi,
  _movexa,
  _stremio,
  _cloudStream,
  _aniyomi,
  _mihon,
  _lnReader,
];
