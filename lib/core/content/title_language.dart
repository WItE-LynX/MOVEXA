import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// Batch A2 CR-38: language badges and the language facet exist only for Anime
/// and Movies & Series, and only when that exact audio language is really
/// present in the title's data (its original audio, dub list or a source
/// observation). Manga and Novels keep translation languages for the detail
/// page but never show them as badges or filters. Content language never
/// changes the title text itself.
bool languageBadgesSupported(ContentType type) => !type.isReading;

/// A6-D10: TMDB supplies spoken languages, which are real audio evidence once
/// `mapTmdbDetailsToMediaTitle` maps them onto the title. Nothing is suppressed
/// by metadata provider any more: a TMDB title follows the same truth rules as
/// every other watching title.
bool languageAvailableFor(
  MediaTitle title,
  ContentType type,
  String language, {
  Iterable<String> observedAudio = const <String>[],
}) {
  if (!languageBadgesSupported(type)) return false;
  final String needle = language.trim().toLowerCase();
  if (needle.isEmpty) return false;
  final String original = originalAudioLanguageFor(title, type);
  return (original.isNotEmpty && original.toLowerCase() == needle) ||
      title.dubLanguages.any((String value) => value.toLowerCase() == needle) ||
      observedAudio.any((String value) => value.toLowerCase() == needle);
}

/// Languages a watching filter may match: the original audio language plus
/// every known dub. Subtitle tracks are not audio and are represented by the
/// SUB fallback badge instead. Reading types return an empty list because they
/// have no language facet.
List<String> languagesFor(MediaTitle title, ContentType type) {
  if (type.isReading) return const <String>[];
  final Map<String, String> unique = <String, String>{};
  for (final String value in <String>[
    originalAudioLanguageFor(title, type),
    ...title.dubLanguages,
  ]) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) continue;
    unique.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
  }
  return unique.values.toList(growable: false);
}

/// Poster badge preference chain:
/// 1. a selected non-English language confirmed by metadata or a source
///    observation prints that selected language (`HINDI`);
/// 2. otherwise English confirmed as audio (original, dub list or observation)
///    prints `DUB`;
/// 3. otherwise `SUB`.
///
/// The original or any other unselected language is never printed as a badge,
/// and selecting English only ever produces `DUB` or `SUB`, never `ENGLISH`.
/// Reading types return null.
String? posterLanguageBadge(
  MediaTitle title,
  ContentType type,
  String? chosenLanguage, {
  Iterable<String> observedAudio = const <String>[],
}) {
  if (!languageBadgesSupported(type)) return null;
  final String chosen = chosenLanguage?.trim() ?? '';
  final bool englishChosen = chosen.toLowerCase() == 'english';
  if (chosen.isNotEmpty &&
      !englishChosen &&
      languageAvailableFor(
        title,
        type,
        chosen,
        observedAudio: observedAudio,
      )) {
    return chosen.toUpperCase();
  }
  if (_englishAudioAvailable(title, type, observedAudio)) return 'DUB';
  return 'SUB';
}

bool _englishAudioAvailable(
  MediaTitle title,
  ContentType type,
  Iterable<String> observedAudio,
) {
  bool isEnglish(String value) => value.trim().toLowerCase() == 'english';
  if (isEnglish(originalAudioLanguageFor(title, type))) return true;
  return title.dubLanguages.any(isEnglish) || observedAudio.any(isEnglish);
}

/// The title's real original audio language, when the metadata layer names it
/// or AniList's country of origin is enough to identify the common language of
/// the animation. Empty means "not known", never a guessed chosen language.
String originalAudioLanguageFor(MediaTitle title, ContentType type) {
  if (!languageBadgesSupported(type)) return '';
  final String original = title.originalLanguage.trim();
  if (original.isNotEmpty) return original;
  if (type != ContentType.anime) return '';
  switch (title.origin.trim().toLowerCase()) {
    case 'japan':
      return 'Japanese';
    case 'china':
    case 'taiwan':
      return 'Chinese';
    case 'south korea':
    case 'korea':
      return 'Korean';
    case 'thailand':
      return 'Thai';
    case 'united states':
    case 'united kingdom':
    case 'canada':
    case 'australia':
    case 'new zealand':
    case 'ireland':
      return 'English';
    default:
      return '';
  }
}

/// The content language is a badge preference, never a title translation. The
/// title text stays exactly what metadata supplied.
String titleWithLanguage(
  MediaTitle title,
  ContentType type,
  String? chosenLanguage,
) {
  return title.title;
}
