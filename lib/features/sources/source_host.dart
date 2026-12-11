import 'package:flutter/foundation.dart';

import 'extension_host.dart';
import 'mihon_host.dart';

/// Routes source calls to the host that can execute the installed file.
///
/// CloudStream `.cs3` plugins go through [ExtensionHost]; Mihon `.apk`
/// extensions go through [MihonHost]. The provider token returned by the Mihon
/// host starts with `mihon:`, which keeps routing unambiguous after a saved
/// match is restored in a later process.
class SourceHost {
  const SourceHost._();

  static bool get supported => ExtensionHost.supported;

  static bool isMihonPath(String path) {
    return path.toLowerCase().endsWith('.apk');
  }

  static bool isMihonProvider(String provider) {
    return provider.startsWith('mihon:');
  }

  static Future<List<ExtensionProvider>> load(String path) {
    if (isMihonPath(path)) {
      return MihonHost.load(path);
    }
    return ExtensionHost.load(path);
  }

  static Future<List<ExtensionSearchResult>> search({
    required String provider,
    required String query,
  }) {
    if (isMihonProvider(provider)) {
      return MihonHost.search(provider: provider, query: query);
    }
    return ExtensionHost.search(provider: provider, query: query);
  }

  static Future<ExtensionMedia?> loadMedia({
    required String provider,
    required String url,
    String? name,
    bool silent = false,
  }) {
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

  static Future<List<SourcePage>> pages({
    required String provider,
    required String data,
  }) {
    if (isMihonProvider(provider)) {
      return MihonHost.pages(provider: provider, data: data);
    }
    return Future<List<SourcePage>>.value(const <SourcePage>[]);
  }

  /// True when the installed extension exposes its own settings screen.
  static Future<bool> hasSettings({required String provider}) {
    if (isMihonProvider(provider)) {
      return MihonHost.hasSettings(provider: provider);
    }
    return ExtensionHost.hasSettings(provider: provider);
  }

  /// Opens the extension's own settings UI.
  ///
  /// CloudStream plugins show a native Material screen; Mihon extensions build
  /// an `androidx.preference` screen which the host renders in a themed
  /// activity.
  static Future<bool> openSettings({
    required String provider,
    String? title,
  }) {
    if (isMihonProvider(provider)) {
      return MihonHost.openSettings(provider: provider, title: title);
    }
    return ExtensionHost.openSettings(provider: provider);
  }

  /// The site URL used for the Cloudflare and sign-in WebViews.
  static Future<String?> sourceUrl(String provider) {
    if (isMihonProvider(provider)) {
      return MihonHost.sourceUrl(provider: provider);
    }
    return ExtensionHost.liveMainUrl(provider: provider);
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
    if (isMihonPath(path)) {
      return MihonHost.uninstall(path);
    }
    return ExtensionHost.uninstall(path);
  }

  /// Debug-only capability probe used by tests.
  @visibleForTesting
  static String hostFor(String providerOrPath) {
    if (isMihonProvider(providerOrPath) || isMihonPath(providerOrPath)) {
      return 'mihon';
    }
    return 'cloudstream';
  }
}
