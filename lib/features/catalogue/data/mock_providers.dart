import '../../../core/content/content_type.dart';
import '../../home/models/home_models.dart';
import 'mock_catalogue.dart';

/// CR-27 local streaming-provider data.
///
/// These are names only, used to organise the fictional catalogue. No official
/// logo, colour or artwork is bundled: the default tile is an original gradient
/// with the provider's initial. A user may drop a logo into
/// `user_assets/streaming_logos/<id>.png`; `tools/optimize_provider_logos.py`
/// bundles it with an ASSET_INDEX "user-provided" entry.
class StreamingProvider {
  const StreamingProvider({
    required this.id,
    required this.name,
    required this.types,
    required this.tintIndex,
  });

  final String id;
  final String name;
  final Set<ContentType> types;
  final int tintIndex;

  String get initial => name.isEmpty ? '?' : name.substring(0, 1);

  bool carries(ContentType type) => types.contains(type);

  bool get animeOnly =>
      types.length == 1 && types.contains(ContentType.anime);
}

const List<StreamingProvider> kStreamingProviders = <StreamingProvider>[
  StreamingProvider(
    id: 'crunchyroll',
    name: 'Crunchyroll',
    types: <ContentType>{ContentType.anime},
    tintIndex: 1,
  ),
  StreamingProvider(
    id: 'netflix',
    name: 'Netflix',
    types: <ContentType>{ContentType.anime, ContentType.movieTv},
    tintIndex: 2,
  ),
  StreamingProvider(
    id: 'prime',
    name: 'Prime Video',
    types: <ContentType>{ContentType.anime, ContentType.movieTv},
    tintIndex: 0,
  ),
  StreamingProvider(
    id: 'disney',
    name: 'Disney+',
    types: <ContentType>{ContentType.anime, ContentType.movieTv},
    tintIndex: 3,
  ),
  StreamingProvider(
    id: 'jiohotstar',
    name: 'JioHotstar',
    types: <ContentType>{ContentType.anime, ContentType.movieTv},
    tintIndex: 4,
  ),
  StreamingProvider(
    id: 'hbo',
    name: 'HBO Max',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 5,
  ),
  StreamingProvider(
    id: 'apple',
    name: 'Apple TV+',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 6,
  ),
  StreamingProvider(
    id: 'hulu',
    name: 'Hulu',
    types: <ContentType>{ContentType.anime, ContentType.movieTv},
    tintIndex: 7,
  ),
  StreamingProvider(
    id: 'paramount',
    name: 'Paramount+',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 1,
  ),
  StreamingProvider(
    id: 'peacock',
    name: 'Peacock',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 3,
  ),
  StreamingProvider(
    id: 'sonyliv',
    name: 'SonyLIV',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 4,
  ),
  StreamingProvider(
    id: 'zee5',
    name: 'ZEE5',
    types: <ContentType>{ContentType.movieTv},
    tintIndex: 5,
  ),
];

StreamingProvider? providerById(String id) {
  for (final StreamingProvider provider in kStreamingProviders) {
    if (provider.id == id) return provider;
  }
  return null;
}

List<StreamingProvider> providersForType(ContentType type) => kStreamingProviders
    .where((StreamingProvider provider) => provider.carries(type))
    .toList(growable: false);

/// Provider catalogues ignore the active content type on purpose: Crunchyroll
/// can show anime while Movies & Series is active. Kids Mode still applies.
List<CatalogueEntry> titlesForProvider(
  StreamingProvider provider, {
  bool kidsMode = false,
}) {
  final List<CatalogueEntry> entries = MockCatalogue.visibleAll(
    kidsMode: kidsMode,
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
