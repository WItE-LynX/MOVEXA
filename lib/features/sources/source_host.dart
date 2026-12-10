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
  }) {
    if (isMihonProvider(provider)) {
      return MihonHost.loadMedia(
        provider: provider,
        url: url,
        name: name,
      );
    }
    return ExtensionHost.loadMedia(provider: provider, url: url);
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
