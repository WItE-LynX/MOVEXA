import '../../features/home/models/home_models.dart';
import 'content_type.dart';

/// Batch A2 CR-38: badges, the `[Language]` suffix and the language facet
/// exist only for Anime and Movies & Series, and only when that exact audio
/// language is really present in the title's data. Manga and Novels keep
/// translation languages for the detail page but never show them as badges,
/// suffixes or filters.
bool languageBadgesSupported(ContentType type) => !type.isReading;

bool languageAvailableFor(
  MediaTitle title,
  ContentType type,
  String language, {
  Iterable<String> observedAudio = const <String>[],
}) {
  if (!languageBadgesSupported(type)) return false;
  final String needle = language.toLowerCase();
  return title.dubLanguages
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
  if (chosenLanguage != null &&
      chosenLanguage.isNotEmpty &&
      languageAvailableFor(
        title,
        type,
        chosenLanguage,
        observedAudio: observedAudio,
      )) {
    // The chosen audio is the poster claim: true Hindi reads HINDI, a source
    // observation reads the same way, and an English-only title stays DUB.
    // English is the app's fallback dub language, so it uses the DUB badge
    // rather than claiming an English original.
    return chosenLanguage.trim().toLowerCase() == 'english'
        ? 'DUB'
        : chosenLanguage.toUpperCase();
  }
  if (title.dubLanguages.isNotEmpty || observedAudio.isNotEmpty) return 'DUB';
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
