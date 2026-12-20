import 'package:flutter/foundation.dart';

import 'aniyomi_host.dart';
import 'extension_host.dart';
import 'mihon_host.dart';
import 'movexa_host.dart';

/// Routes source calls to the host that can execute the installed file.
///
/// CloudStream `.cs3` plugins go through [ExtensionHost]; Mihon and Aniyomi
/// `.apk` extensions go through [MihonHost] and [AniyomiHost]; MOVEXA `.js`
/// providers go through [MovexaHost]. The provider token returned by each host
/// starts with `mihon:`, `aniyomi:` or `movexa:`, which keeps routing
/// unambiguous after a saved match is restored in a later process. Installed
/// files also encode their host directory, so a cold start can reload the
/// right engine before a provider token exists.
typedef SourceInstaller = Future<List<ExtensionProvider>> Function({
  required String url,
  String? sha256,
  String? name,
  String? ecosystemId,
});

class SourceHost {
  const SourceHost._();

  static bool get supported =>
      debugSupported ?? (ExtensionHost.supported || MovexaHost.supported);

  /// Test seam: overrides host availability on non-Android test runners.
  @visibleForTesting
  static bool? debugSupported;

  /// Test seam: replaces the platform install channel in widget tests.
  @visibleForTesting
  static SourceInstaller? debugInstaller;

  /// Test seam: replaces the platform uninstall channel in tests.
  @visibleForTesting
  static Future<void> Function(String path)? debugUninstaller;

  static bool isAniyomiPath(String path) {
    final String normalized = path.replaceAll('\\', '/').toLowerCase();
    return normalized.endsWith('.apk') && normalized.contains('/aniyomi/');
  }

  static bool isMihonPath(String path) {
    return path.toLowerCase().endsWith('.apk') && !isAniyomiPath(path);
  }

  static bool isMovexaPath(String path) => MovexaHost.isMovexaPath(path);

  static bool isAniyomiProvider(String provider) {
    return provider.startsWith('aniyomi:');
  }

  static bool isMihonProvider(String provider) {
    return provider.startsWith('mihon:');
  }

  static bool isMovexaProvider(String provider) {
    return MovexaHost.isMovexaProvider(provider);
  }

  static bool _isMovexaInstall(String url, String? ecosystemId) {
    if (ecosystemId == 'movexa') return true;
    // An explicit ecosystem belongs to its own host even when its file has a
    // `.js` extension (for example LNReader plugins). Only an unlabelled
    // `.js` URL falls through to the MOVEXA runtime.
    if (ecosystemId != null) return false;
    final Uri? uri = Uri.tryParse(url.trim());
    final String path = (uri?.path ?? url).toLowerCase();
    return path.endsWith('.js');
  }

  /// Downloads and loads an extension binary for [ecosystemId].
  ///
  /// MOVEXA `.js` providers use [MovexaHost]; `mihon` and `aniyomi` use their
  /// APK hosts; everything else is a CloudStream `.cs3` plugin. Callers that
  /// already know the ecosystem should prefer this over choosing a host
  /// themselves.
  static Future<List<ExtensionProvider>> install({
    required String url,
    String? sha256,
    String? name,
    String? ecosystemId,
  }) {
    final SourceInstaller? override = debugInstaller;
    if (override != null) {
      return override(
        url: url,
        sha256: sha256,
        name: name,
        ecosystemId: ecosystemId,
      );
    }
    if (_isMovexaInstall(url, ecosystemId)) {
      return MovexaHost.instance.install(url: url, sha256: sha256, name: name);
    }
    if (ecosystemId == 'aniyomi') {
      return AniyomiHost.install(url: url, sha256: sha256, name: name);
    }
    if (ecosystemId == 'mihon') {
      return MihonHost.install(url: url, sha256: sha256, name: name);
    }
    return ExtensionHost.install(url: url, sha256: sha256, name: name);
  }

  static Future<List<ExtensionProvider>> load(String path) {
    if (isMovexaPath(path)) {
      return MovexaHost.instance.load(path);
    }
    if (isAniyomiPath(path)) {
      return AniyomiHost.load(path);
    }
    if (isMihonPath(path)) {
      return MihonHost.load(path);
    }
    return ExtensionHost.load(path);
  }

  static Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.search(provider: provider, query: query);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.search(provider: provider, query: query);
    }
    if (isMihonProvider(provider)) {
      return MihonHost.search(provider: provider, query: query);
    }
    return ExtensionHost.search(provider: provider, query: query);
  }

  /// Reads one page of a provider's home/list feed.
  static Future<ExtensionHomePage?> homePage({
    required String provider,
    required String data,
    int page = 1,
    bool silent = true,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.homePage(
        provider: provider,
        data: data,
        page: page,
        silent: silent,
      );
    }
    if (isAniyomiProvider(provider) || isMihonProvider(provider)) {
      // Neither the Mihon reader host nor the Aniyomi video host exposes a
      // CloudStream home-page feed. Never forward their tokens to the
      // CloudStream extension channel.
      return Future<ExtensionHomePage?>.value();
    }
    return ExtensionHost.homePage(
      provider: provider,
      data: data,
      page: page,
      silent: silent,
    );
  }

  static Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.loadMedia(
        provider: provider,
        url: url,
        name: name,
        silent: silent,
      );
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.loadMedia(
        provider: provider,
        url: url,
        name: name,
        silent: silent,
      );
    }
    if (isMihonProvider(provider)) {
      return MihonHost.loadMedia(
        provider: provider,
        url: url,
        name: name,
        silent: silent,
      );
    }
    return ExtensionHost.loadMedia(
      provider: provider,
      url: url,
      silent: silent,
    );
  }

  /// Resolves the playable links for one episode/chapter.
  ///
  /// CloudStream can stream links in over several polls; Aniyomi and MOVEXA
  /// return one finished list. Both expose the same `done` flag to the UI.
  static Future<ExtensionLinks> links({
    required String provider,
    required String data,
    bool fast = false,
    bool silent = false,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.links(
        provider: provider,
        data: data,
        fast: fast,
        silent: silent,
      );
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.links(
        provider: provider,
        data: data,
        fast: fast,
        silent: silent,
      );
    }
    if (isMihonProvider(provider)) {
      // Mihon extensions are reading-only. They have no CloudStream `links`
      // channel method, so an empty completed result keeps playback and
      // download flows on their normal "no playable link" path.
      return Future<ExtensionLinks>.value(_noVideoLinks);
    }
    return ExtensionHost.links(
      provider: provider,
      data: data,
      fast: fast,
      silent: silent,
    );
  }

  static Future<ExtensionLinks> pollLinks({
    required String provider,
    required String data,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.pollLinks(provider: provider, data: data);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.pollLinks(provider: provider, data: data);
    }
    if (isMihonProvider(provider)) {
      return Future<ExtensionLinks>.value(_noVideoLinks);
    }
    return ExtensionHost.pollLinks(provider: provider, data: data);
  }

  static Future<void> cancelLinks({
    required String provider,
    required String data,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.cancelLinks(provider: provider, data: data);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.cancelLinks(provider: provider, data: data);
    }
    if (isMihonProvider(provider)) {
      return Future<void>.value();
    }
    return ExtensionHost.cancelLinks(provider: provider, data: data);
  }

  static const ExtensionLinks _noVideoLinks = ExtensionLinks(
    links: <ExtensionLink>[],
    subtitles: <ExtensionSubtitle>[],
    completed: true,
    done: true,
  );

  /// Test seam: replaces the platform page fetch in widget tests.
  @visibleForTesting
  static Future<List<SourcePage>> Function({
    required String provider,
    required String data,
  })? debugPagesLoader;

  static Future<List<SourcePage>> pages({
    required String provider,
    required String data,
  }) {
    final Future<List<SourcePage>> Function({
      required String provider,
      required String data,
    })? loader = debugPagesLoader;
    if (loader != null) return loader(provider: provider, data: data);
    if (isMihonProvider(provider)) {
      return MihonHost.pages(provider: provider, data: data);
    }
    return Future<List<SourcePage>>.value(const <SourcePage>[]);
  }

  /// True when the installed extension exposes its own settings screen.
  static Future<bool> hasSettings({required String provider}) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.hasSettings(provider: provider);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.hasSettings(provider: provider);
    }
    if (isMihonProvider(provider)) {
      return MihonHost.hasSettings(provider: provider);
    }
    return ExtensionHost.hasSettings(provider: provider);
  }

  /// Opens the extension's own settings UI.
  ///
  /// CloudStream plugins show a native Material screen; Mihon and Aniyomi
  /// extensions build an `androidx.preference` screen which the host renders in
  /// a themed activity.
  static Future<bool> openSettings({
    required String provider,
    String? title,
  }) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.openSettings(provider: provider, title: title);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.openSettings(provider: provider, title: title);
    }
    if (isMihonProvider(provider)) {
      return MihonHost.openSettings(provider: provider, title: title);
    }
    return ExtensionHost.openSettings(provider: provider);
  }

  /// The site URL used for the Cloudflare and sign-in WebViews.
  static Future<String?> sourceUrl(String provider) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.sourceUrl(provider);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.sourceUrl(provider: provider);
    }
    if (isMihonProvider(provider)) {
      return MihonHost.sourceUrl(provider: provider);
    }
    return ExtensionHost.liveMainUrl(provider: provider);
  }

  static Future<String?> sourceName(String provider) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.sourceName(provider);
    }
    if (isAniyomiProvider(provider)) {
      return AniyomiHost.sourceName(provider: provider);
    }
    if (isMihonProvider(provider)) {
      return MihonHost.sourceName(provider: provider);
    }
    return Future<String?>.value(null);
  }

  /// Clears provider-scoped state (settings/cookies/cached links).
  static Future<bool> resetData({required String provider}) {
    if (isMovexaProvider(provider)) {
      return MovexaHost.instance.resetData(provider: provider);
    }
    if (isAniyomiProvider(provider) || isMihonProvider(provider)) {
      return Future<bool>.value(false);
    }
    return ExtensionHost.resetData(provider: provider);
  }

  /// Opens [url] in the host WebView, sharing cookies with the extension.
  static Future<bool> openWebView({
    required String url,
    required String title,
    String? provider,
    bool stayOpen = false,
  }) {
    return ExtensionHost.openWebView(
      url: url,
      title: title,
      provider: provider,
      stayOpen: stayOpen,
    );
  }

  static Future<void> uninstall(String path) {
    final Future<void> Function(String path)? override = debugUninstaller;
    if (override != null) return override(path);
    if (isMovexaPath(path)) {
      return MovexaHost.instance.uninstall(path);
    }
    if (isAniyomiPath(path)) {
      return AniyomiHost.uninstall(path);
    }
    if (isMihonPath(path)) {
      return MihonHost.uninstall(path);
    }
    return ExtensionHost.uninstall(path);
  }

  /// Debug-only capability probe used by tests.
  @visibleForTesting
  static String hostFor(String providerOrPath) {
    if (isMovexaProvider(providerOrPath) || isMovexaPath(providerOrPath)) {
      return 'movexa';
    }
    if (isAniyomiProvider(providerOrPath) || isAniyomiPath(providerOrPath)) {
      return 'aniyomi';
    }
    if (isMihonProvider(providerOrPath) || isMihonPath(providerOrPath)) {
      return 'mihon';
    }
    return 'cloudstream';
  }
}
