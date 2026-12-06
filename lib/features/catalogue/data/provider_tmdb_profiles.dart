/// TMDB discovery shape for a streaming service.
///
/// A provider page must show titles that make sense for that brand: Crunchyroll
/// is anime-only, Acorn TV leans British/Commonwealth, Shahid is Arabic, and so
/// on. The profile is metadata only; it never claims a title is streamable on
/// that service.
class ProviderTmdbProfile {
  const ProviderTmdbProfile({
    this.genres = const <String>[],
    this.originalLanguages = const <String>[],
    this.countries = const <String>[],
    this.formats = const <String>['Movie', 'Series'],
    this.sort = 'POPULARITY_DESC',
  });

  final List<String> genres;
  final List<String> originalLanguages;
  final List<String> countries;
  final List<String> formats;
  final String sort;

  bool get isSpecific =>
      genres.isNotEmpty || originalLanguages.isNotEmpty || countries.isNotEmpty;
}

/// Movies & Series providers keep a broad catalogue unless the brand has an
/// obvious regional or genre identity.
const ProviderTmdbProfile kGenericProviderProfile = ProviderTmdbProfile();

/// Anime is always TMDB animation from Japan. If TMDB has no match the caller
/// keeps the bundled local anime placeholders.
const ProviderTmdbProfile kAnimeProviderProfile = ProviderTmdbProfile(
  genres: <String>['Animation'],
  originalLanguages: <String>['ja'],
);

const Map<String, ProviderTmdbProfile> _profiles =
    <String, ProviderTmdbProfile>{
  'sonyliv': ProviderTmdbProfile(countries: <String>['IN']),
  'zee5': ProviderTmdbProfile(countries: <String>['IN']),
  'jiohotstar': ProviderTmdbProfile(countries: <String>['IN']),
  'amazon-mx-player': ProviderTmdbProfile(countries: <String>['IN']),
  'hbo': ProviderTmdbProfile(countries: <String>['US']),
  'apple': ProviderTmdbProfile(countries: <String>['US']),
  'hulu': ProviderTmdbProfile(countries: <String>['US']),
  'paramount': ProviderTmdbProfile(countries: <String>['US']),
  'peacock': ProviderTmdbProfile(countries: <String>['US']),
  'hoichoi': ProviderTmdbProfile(originalLanguages: <String>['bn']),
  'sun-nxt': ProviderTmdbProfile(originalLanguages: <String>['ta', 'te']),
  'kocowa': ProviderTmdbProfile(originalLanguages: <String>['ko']),
  'shahid-vip': ProviderTmdbProfile(originalLanguages: <String>['ar']),
  'acorn-tv': ProviderTmdbProfile(
    countries: <String>['GB', 'AU', 'NZ', 'CA'],
  ),
  'bbc-iplayer': ProviderTmdbProfile(countries: <String>['GB']),
  'channel-4': ProviderTmdbProfile(countries: <String>['GB']),
  'channel-4-plus': ProviderTmdbProfile(countries: <String>['GB']),
  'channel-5': ProviderTmdbProfile(countries: <String>['GB']),
  'itvx': ProviderTmdbProfile(countries: <String>['GB']),
  'itvx-premium': ProviderTmdbProfile(countries: <String>['GB']),
  'stv-player': ProviderTmdbProfile(countries: <String>['GB']),
  'uktv-play': ProviderTmdbProfile(countries: <String>['GB']),
  's4c-clic': ProviderTmdbProfile(countries: <String>['GB']),
  'now-tv': ProviderTmdbProfile(countries: <String>['GB']),
  'now-tv-cinema': ProviderTmdbProfile(countries: <String>['GB']),
  'sky-go': ProviderTmdbProfile(countries: <String>['GB']),
  'arte': ProviderTmdbProfile(countries: <String>['FR', 'DE']),
  'caixaforum-plus': ProviderTmdbProfile(countries: <String>['ES']),
  'takflix': ProviderTmdbProfile(originalLanguages: <String>['uk']),
  'klassiki': ProviderTmdbProfile(originalLanguages: <String>['ru']),
  'shudder': ProviderTmdbProfile(genres: <String>['Horror']),
  'bloodstream': ProviderTmdbProfile(genres: <String>['Horror']),
  'arrow': ProviderTmdbProfile(genres: <String>['Horror', 'Thriller']),
  'cultpix': ProviderTmdbProfile(genres: <String>['Horror', 'Thriller']),
  'curiosity-stream': ProviderTmdbProfile(genres: <String>['Documentary']),
  'docalliance-films-dafilms':
      ProviderTmdbProfile(genres: <String>['Documentary']),
  'docsville': ProviderTmdbProfile(genres: <String>['Documentary']),
  'guidedoc': ProviderTmdbProfile(genres: <String>['Documentary']),
  'true-story': ProviderTmdbProfile(genres: <String>['Documentary']),
  'magellan-tv': ProviderTmdbProfile(genres: <String>['Documentary']),
  'discovery-plus': ProviderTmdbProfile(
    genres: <String>['Documentary', 'Reality'],
  ),
  'broadwayhd': ProviderTmdbProfile(genres: <String>['Music']),
  'pijama-films': ProviderTmdbProfile(
    genres: <String>['Family', 'Animation'],
  ),
  'hayu': ProviderTmdbProfile(genres: <String>['Reality']),
};

ProviderTmdbProfile providerTmdbProfile(String providerId) {
  return _profiles[providerId] ?? kGenericProviderProfile;
}
