/// CR-30 content-language catalogue.
///
/// Common languages are listed first in the order the task specifies, then a
/// broad alphabetical set. Each row keeps the English name and the native name
/// so the picker is searchable in either script. Nothing is downloaded.
class ContentLanguage {
  const ContentLanguage(this.name, this.nativeName);

  /// English name, also used in badges and the `[Hindi]` title suffix.
  final String name;

  /// Native name shown as the secondary line in the picker.
  final String nativeName;
}

const String kDefaultContentLanguage = 'English';

const List<ContentLanguage> kCommonContentLanguages =
    <ContentLanguage>[
  ContentLanguage('English', 'English'),
  ContentLanguage('Hindi', 'हिन्दी'),
  ContentLanguage('Japanese', '日本語'),
  ContentLanguage('Korean', '한국어'),
  ContentLanguage('Chinese', '中文'),
  ContentLanguage('Spanish', 'Español'),
  ContentLanguage('French', 'Français'),
  ContentLanguage('German', 'Deutsch'),
  ContentLanguage('Portuguese', 'Português'),
  ContentLanguage('Arabic', 'العربية'),
  ContentLanguage('Russian', 'Русский'),
  ContentLanguage('Italian', 'Italiano'),
  ContentLanguage('Turkish', 'Türkçe'),
  ContentLanguage('Indonesian', 'Bahasa Indonesia'),
  ContentLanguage('Thai', 'ไทย'),
  ContentLanguage('Vietnamese', 'Tiếng Việt'),
  ContentLanguage('Bengali', 'বাংলা'),
  ContentLanguage('Tamil', 'தமிழ்'),
  ContentLanguage('Telugu', 'తెలుగు'),
  ContentLanguage('Malayalam', 'മലയാളം'),
  ContentLanguage('Kannada', 'ಕನ್ನಡ'),
  ContentLanguage('Marathi', 'मराठी'),
  ContentLanguage('Gujarati', 'ગુજરાતી'),
  ContentLanguage('Punjabi', 'ਪੰਜਾਬੀ'),
  ContentLanguage('Urdu', 'اردو'),
];

const List<ContentLanguage> kMoreContentLanguages =
    <ContentLanguage>[
  ContentLanguage('Afrikaans', 'Afrikaans'),
  ContentLanguage('Albanian', 'Shqip'),
  ContentLanguage('Amharic', 'አማርኛ'),
  ContentLanguage('Armenian', 'Հայերեն'),
  ContentLanguage('Azerbaijani', 'Azərbaycanca'),
  ContentLanguage('Basque', 'Euskara'),
  ContentLanguage('Bosnian', 'Bosanski'),
  ContentLanguage('Bulgarian', 'Български'),
  ContentLanguage('Burmese', 'မြန်မာ'),
  ContentLanguage('Catalan', 'Català'),
  ContentLanguage('Croatian', 'Hrvatski'),
  ContentLanguage('Czech', 'Čeština'),
  ContentLanguage('Danish', 'Dansk'),
  ContentLanguage('Dutch', 'Nederlands'),
  ContentLanguage('Estonian', 'Eesti'),
  ContentLanguage('Filipino', 'Filipino'),
  ContentLanguage('Finnish', 'Suomi'),
  ContentLanguage('Galician', 'Galego'),
  ContentLanguage('Georgian', 'ქართული'),
  ContentLanguage('Greek', 'Ελληνικά'),
  ContentLanguage('Hausa', 'Hausa'),
  ContentLanguage('Hebrew', 'עברית'),
  ContentLanguage('Hungarian', 'Magyar'),
  ContentLanguage('Icelandic', 'Íslenska'),
  ContentLanguage('Igbo', 'Igbo'),
  ContentLanguage('Irish', 'Gaeilge'),
  ContentLanguage('Kazakh', 'Қазақша'),
  ContentLanguage('Khmer', 'ខ្មែរ'),
  ContentLanguage('Lao', 'ລາວ'),
  ContentLanguage('Latvian', 'Latviešu'),
  ContentLanguage('Lithuanian', 'Lietuvių'),
  ContentLanguage('Macedonian', 'Македонски'),
  ContentLanguage('Malay', 'Bahasa Melayu'),
  ContentLanguage('Maori', 'Te Reo Māori'),
  ContentLanguage('Mongolian', 'Монгол'),
  ContentLanguage('Nepali', 'नेपाली'),
  ContentLanguage('Norwegian', 'Norsk'),
  ContentLanguage('Pashto', 'پښتو'),
  ContentLanguage('Persian', 'فارسی'),
  ContentLanguage('Polish', 'Polski'),
  ContentLanguage('Romanian', 'Română'),
  ContentLanguage('Samoan', 'Gagana Samoa'),
  ContentLanguage('Serbian', 'Српски'),
  ContentLanguage('Sinhala', 'සිංහල'),
  ContentLanguage('Slovak', 'Slovenčina'),
  ContentLanguage('Slovenian', 'Slovenščina'),
  ContentLanguage('Somali', 'Soomaali'),
  ContentLanguage('Swahili', 'Kiswahili'),
  ContentLanguage('Swedish', 'Svenska'),
  ContentLanguage('Ukrainian', 'Українська'),
  ContentLanguage('Uzbek', 'Oʻzbekcha'),
  ContentLanguage('Welsh', 'Cymraeg'),
  ContentLanguage('Yoruba', 'Yorùbá'),
  ContentLanguage('Zulu', 'isiZulu'),
];

const List<ContentLanguage> kContentLanguages = <ContentLanguage>[
  ...kCommonContentLanguages,
  ...kMoreContentLanguages,
];

ContentLanguage? contentLanguageByName(String? name) {
  if (name == null || name.isEmpty) return null;
  final String needle = name.toLowerCase();
  for (final ContentLanguage language in kContentLanguages) {
    if (language.name.toLowerCase() == needle) return language;
  }
  return null;
}

/// Case-insensitive search over English and native names.
List<ContentLanguage> searchContentLanguages(String query) {
  final String needle = query.trim().toLowerCase();
  if (needle.isEmpty) return kContentLanguages;
  return kContentLanguages
      .where(
        (ContentLanguage language) =>
            language.name.toLowerCase().contains(needle) ||
            language.nativeName.toLowerCase().contains(needle),
      )
      .toList(growable: false);
}
