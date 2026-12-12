import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// Batch A2 CR-38: language badges and the language facet exist only for Anime
/// and Movies & Series, and only when that exact audio language is really
/// present in the title's data (its original audio, dub list or a source
/// observation). Manga and Novels keep translation languages for the detail
/// page but never show them as badges or filters. Content language never
/// changes the title text itself.
bool languageBadgesSupported(ContentType type) => !type.isReading;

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
      title.dubLanguages
          .any((String value) => value.toLowerCase() == needle) ||
      observedAudio.any((String value) => value.toLowerCase() == needle);
}

/// Languages a watching filter may match. Subtitle tracks are not audio and
/// are represented by the SUB fallback badge instead. Reading types return an
/// empty list because they have no language facet.
List<String> languagesFor(MediaTitle title, ContentType type) {
  if (type.isReading) return const <String>[];
  return title.dubLanguages;
}

String? posterLanguageBadge(
  MediaTitle title,
  ContentType type,
  String? chosenLanguage, {
  Iterable<String> observedAudio = const <String>[],
}) {
  if (!languageBadgesSupported(type)) return null;
  final String original = originalAudioLanguageFor(title, type);
  final String chosen = chosenLanguage?.trim() ?? '';
  if (chosen.isNotEmpty &&
      languageAvailableFor(
        title,
        type,
        chosen,
        observedAudio: observedAudio,
      )) {
    // The chosen audio is the poster claim: true Hindi reads HINDI, a source
    // observation reads the same way, and an English-only title stays DUB.
    // When the chosen audio *is* the original audio, name that language so an
    // English original is not mislabelled as a dub.
    if (original.isNotEmpty && chosen.toLowerCase() == original.toLowerCase()) {
      return original.toUpperCase();
    }
    return chosen.toLowerCase() == 'english' ? 'DUB' : chosen.toUpperCase();
  }
  if (title.dubLanguages.isNotEmpty || observedAudio.isNotEmpty) return 'DUB';
  if (title.subtitleLanguages.isNotEmpty) return 'SUB';
  // Every watching poster keeps a truthful badge even before a source scan.
  // The original audio language is real metadata; it never pretends the chosen
  // content language is available. A HINDI badge therefore still needs a
  // metadata dub/source observation unless Hindi itself is the original audio.
  if (original.isNotEmpty) return original.toUpperCase();
  return null;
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
