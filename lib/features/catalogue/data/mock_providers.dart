import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'mock_catalogue.dart';
import 'provider_seed.dart';

/// CR-27 / CR-41 local streaming-provider data.
///
/// The provider list follows the logo files the user supplied in
/// `D:\MOVEXA\user_assets\streaming_logos`. `tools/optimize_streaming_logos.py`
/// maps those files to the seeds in `provider_seed.dart`, resizes them to
/// 256 px PNGs with transparency, and writes the manifest used by the tests.
/// Providers without a supplied file keep the neutral initial tile.
class StreamingProvider {
  const StreamingProvider({
    required this.id,
    required this.name,
    required this.types,
    required this.tintIndex,
    required this.logoTone,
    this.logoAsset,
    this.logoLightAsset,
  });

  final String id;
  final String name;
  final Set<ContentType> types;
  final int tintIndex;
  final ProviderLogoTone logoTone;

  /// Bundled primary logo. Null only for the five providers without a file.
  final String? logoAsset;

  /// Bundled alternate drawn for light backgrounds, when supplied.
  final String? logoLightAsset;

  String get initial => name.isEmpty ? '?' : name.substring(0, 1);

  bool get hasLogo => logoAsset != null;

  bool carries(ContentType type) => types.contains(type);

  bool get animeOnly => types.length == 1 && types.contains(ContentType.anime);

  /// The correct mark for the current theme. The light alternate is used only
  /// when the user supplied one; otherwise the primary mark is kept.
  String? logoFor({required bool lightTheme}) =>
      lightTheme && logoLightAsset != null ? logoLightAsset : logoAsset;

  /// Whether the rounded tile keeps a dark backing. Light marks need a dark
  /// tile even in the light theme, and black marks need a light tile even in
  /// the dark theme. Coloured marks follow the theme.
  bool darkTileFor({required bool lightTheme}) {
    switch (logoTone) {
      case ProviderLogoTone.darkTile:
        return true;
      case ProviderLogoTone.lightTile:
        return false;
      case ProviderLogoTone.auto:
        return !lightTheme;
    }
  }
}

StreamingProvider _fromSeed(ProviderSeed seed, int index) {
  return StreamingProvider(
    id: seed.id,
    name: seed.name,
    types: <ContentType>{
      if (seed.movieTv) ContentType.movieTv,
      if (seed.anime) ContentType.anime,
    },
    tintIndex: index,
    logoTone: seed.logoTone,
    logoAsset: seed.logoAsset,
    logoLightAsset: seed.logoLightAsset,
  );
}

/// All providers, in the supplied-file order: the twelve original providers
/// first, then the remaining supplied brands alphabetically. See All lists
/// this whole list.
final List<StreamingProvider> kStreamingProviders = <StreamingProvider>[
  for (int index = 0; index < kProviderSeeds.length; index++)
    _fromSeed(kProviderSeeds[index], index),
];

/// A short, recognisable Home row. Every entry has a supplied logo and local
/// titles. See All remains the complete directory.
final List<StreamingProvider> kFeaturedStreamingProviders = kFeaturedProviderIds
    .map(providerById)
    .whereType<StreamingProvider>()
    .toList(growable: false);

StreamingProvider? providerById(String id) {
  for (final StreamingProvider provider in kStreamingProviders) {
    if (provider.id == id) return provider;
  }
  return null;
}

List<StreamingProvider> providersForType(ContentType type) =>
    kStreamingProviders
        .where((StreamingProvider provider) => provider.carries(type))
        .toList(growable: false);

/// Provider catalogues ignore the active content type on purpose: Crunchyroll
/// can show anime while Movies & Series is active. Kids Mode still applies.
List<CatalogueEntry> titlesForProvider(
  StreamingProvider provider, {
  bool kidsMode = false,
  bool adultMode = false,
}) {
  final List<CatalogueEntry> entries = MockCatalogue.visibleAll(
    kidsMode: kidsMode,
    adultMode: adultMode,
  ).where((CatalogueEntry entry) {
    return provider.carries(entry.contentType) &&
        entry.title.providerIds.contains(provider.id);
  }).toList();
  entries.sort((CatalogueEntry a, CatalogueEntry b) {
    final DateTime? left = a.title.releaseDateTime;
    final DateTime? right = b.title.releaseDateTime;
    if (left != null && right != null) return right.compareTo(left);
    return b.title.year.compareTo(a.title.year);
  });
  return entries;
}

/// New releases first, then the rest. A provider with fewer than four titles
/// keeps everything in the first group so the page never invents data.
List<CatalogueEntry> providerNewReleases(
  List<CatalogueEntry> entries,
) {
  if (entries.length <= 2) return entries;
  return entries.take(3).toList(growable: false);
}

List<CatalogueEntry> providerMore(
  List<CatalogueEntry> entries,
) {
  if (entries.length <= 2) return const <CatalogueEntry>[];
  return entries.skip(3).toList(growable: false);
}

/// Titles that carry at least one language for the filter sheet.
List<MediaTitle> providerTitles(StreamingProvider provider) => <MediaTitle>[
      for (final CatalogueEntry entry in titlesForProvider(provider))
        entry.title,
    ];
