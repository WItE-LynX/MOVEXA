import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// CR-30 language rules for badges and title suffixes.
///
/// Watching types count a language as available only when it has a dub/audio
/// track. Reading types count a translation. A chosen language that is not
/// available falls back to the small DUB/SUB badge, or to the first available
/// translation for Manga/Novels; with no translations at all there is no badge.
bool languageAvailableFor(
  MediaTitle title,
  ContentType type,
  String language,
) {
  final String needle = language.toLowerCase();
  final List<String> source =
      type.isReading ? title.translationLanguages : title.dubLanguages;
  return source.any((String value) => value.toLowerCase() == needle);
}

/// Languages the CR-29 filter may match. CR-29 names this "audio or
/// translation language", so watching types expose dub audio only; subtitle
/// tracks are not audio and are represented by the SUB badge instead.
List<String> languagesFor(MediaTitle title, ContentType type) {
  if (type.isReading) return title.translationLanguages;
  return title.dubLanguages;
}

String? posterLanguageBadge(
  MediaTitle title,
  ContentType type,
  String? chosenLanguage,
) {
  if (chosenLanguage != null &&
      chosenLanguage.isNotEmpty &&
      languageAvailableFor(title, type, chosenLanguage)) {
    return chosenLanguage;
  }
  if (type.isReading) {
    return title.translationLanguages.isEmpty
        ? null
        : title.translationLanguages.first;
  }
  if (title.dubLanguages.isNotEmpty) return 'DUB';
  if (title.subtitleLanguages.isNotEmpty) return 'SUB';
  return null;
}

/// The chosen language is appended only when the title actually carries it.
String titleWithLanguage(
  MediaTitle title,
  ContentType type,
  String? chosenLanguage,
) {
  if (chosenLanguage == null ||
      chosenLanguage.isEmpty ||
      !languageAvailableFor(title, type, chosenLanguage)) {
    return title.title;
  }
  return '${title.title} [$chosenLanguage]';
}
