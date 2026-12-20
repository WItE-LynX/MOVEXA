import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_filters.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/tmdb_mapping.dart';
import 'package:movexa/features/metadata/data/tmdb_models.dart';

import 'test_harness.dart';

Map<String, dynamic> _spoken(
  String code,
  String name, {
  String? englishName,
}) =>
    <String, dynamic>{
      'iso_639_1': code,
      'name': name,
      'english_name': englishName ?? name,
    };

Map<String, dynamic> _detailsJson({
  required String original,
  required List<Map<String, dynamic>> spoken,
  bool tv = false,
}) =>
    <String, dynamic>{
      'id': 501,
      'title': 'Language Fixture',
      'name': 'Language Fixture',
      'original_title': 'Language Fixture',
      'original_name': 'Language Fixture',
      'overview': 'Fixture overview.',
      'poster_path': '/language-poster.jpg',
      'backdrop_path': '/language-backdrop.jpg',
      'release_date': tv ? '2024-01-15' : '2024-05-01',
      'first_air_date': tv ? '2024-01-15' : null,
      'runtime': 140,
      'episode_run_time': <int>[45],
      'status': tv ? 'Returning Series' : 'Released',
      'vote_average': 7.5,
      'vote_count': 120,
      'adult': false,
      'original_language': original,
      'origin_country': <String>['IN'],
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 18, 'name': 'Drama'},
      ],
      'spoken_languages': spoken,
    };

TmdbTitleDetails _details({
  required String original,
  required List<Map<String, dynamic>> spoken,
  bool tv = false,
}) =>
    TmdbTitleDetails.fromJson(
      _detailsJson(original: original, spoken: spoken, tv: tv),
      isMovie: !tv,
      region: 'IN',
    );

MediaTitle _base({
  String id = 'tmdb-movie-501',
  String type = 'Movie',
}) =>
    MediaTitle(
      id: id,
      title: 'Language Fixture',
      tagline: '',
      synopsis: '',
      type: type,
      year: 2024,
      rating: 0,
      genres: const <String>['Drama'],
      artIndex: 5,
    );

CatalogueEntry _entryFromDetails(TmdbTitleDetails details) => CatalogueEntry(
      contentType: ContentType.movieTv,
      title: mapTmdbDetailsToMediaTitle(
        _base(
          id: 'tmdb-${details.mediaType}-${details.id}',
          type: details.isMovie ? 'Movie' : 'Series',
        ),
        details,
      ),
    );

void main() {
  group('TMDB spoken languages become real audio evidence', () {
    test('movie original plus dubs feed languages, badges and audio filter',
        () {
      final TmdbTitleDetails details = _details(
        original: 'hi',
        spoken: <Map<String, dynamic>>[
          _spoken('hi', 'Hindi'),
          _spoken('en', 'English'),
          _spoken('ta', 'Tamil'),
        ],
      );
      final MediaTitle title =
          mapTmdbDetailsToMediaTitle(_base(), details);

      expect(title.originalLanguage, 'Hindi');
      expect(title.dubLanguages, <String>['English', 'Tamil']);
      expect(
        languagesFor(title, ContentType.movieTv),
        <String>['Hindi', 'English', 'Tamil'],
      );
      expect(
        languageAvailableFor(title, ContentType.movieTv, 'Hindi'),
        isTrue,
      );
      expect(
        languageAvailableFor(title, ContentType.movieTv, 'Tamil'),
        isTrue,
      );
      expect(
        languageAvailableFor(title, ContentType.movieTv, 'Japanese'),
        isFalse,
      );

      expect(posterLanguageBadge(title, ContentType.movieTv, 'Hindi'), 'HINDI');
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Tamil'), 'TAMIL');
      expect(posterLanguageBadge(title, ContentType.movieTv, 'English'), 'DUB');
      // A language the movie does not carry falls back to the truthful DUB
      // because English audio is available, never a fake selected label.
      expect(
        posterLanguageBadge(title, ContentType.movieTv, 'Japanese'),
        'DUB',
      );

      final CatalogueEntry entry = CatalogueEntry(
        contentType: ContentType.movieTv,
        title: title,
      );
      expect(
        filterFacetValues(entry, FilterFacetId.audio),
        <String>{'Hindi', 'English', 'Tamil'},
      );
      expect(
        filterFacetValues(entry, FilterFacetId.originalLanguage),
        <String>{'Hindi'},
      );

      final List<CatalogueEntry> filtered = applyContentFilters(
        <CatalogueEntry>[entry],
        const ContentFilters(audioLanguages: <String>{'Tamil'}),
      );
      expect(filtered, hasLength(1));
      expect(
        applyContentFilters(
          <CatalogueEntry>[entry],
          const ContentFilters(audioLanguages: <String>{'Japanese'}),
        ),
        isEmpty,
      );
    });

    test('series keeps its original language and every spoken dub', () {
      final TmdbTitleDetails details = _details(
        original: 'ko',
        tv: true,
        spoken: <Map<String, dynamic>>[
          _spoken('ko', 'Korean'),
          _spoken('en', 'English'),
          _spoken('ja', 'Japanese'),
        ],
      );
      final MediaTitle title = mapTmdbDetailsToMediaTitle(
        _base(id: 'tmdb-tv-501', type: 'Series'),
        details,
      );

      expect(title.originalLanguage, 'Korean');
      expect(title.dubLanguages, <String>['English', 'Japanese']);
      expect(
        languagesFor(title, ContentType.movieTv),
        <String>['Korean', 'English', 'Japanese'],
      );
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Japanese'),
          'JAPANESE');
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Korean'),
          'KOREAN');
      // Selected language the show does not carry still resolves truthfully.
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Hindi'), 'DUB');
    });

    test('original language is excluded and duplicates are collapsed', () {
      final TmdbTitleDetails details = _details(
        original: 'hi',
        spoken: <Map<String, dynamic>>[
          // Same original code, and the same name under another code.
          _spoken('hi', 'Hindi'),
          _spoken('', 'Hindi'),
          _spoken('en', 'English'),
          _spoken('en', 'English', englishName: 'English'),
          _spoken('ta', 'Tamil', englishName: 'Tamil'),
        ],
      );
      final MediaTitle title =
          mapTmdbDetailsToMediaTitle(_base(), details);

      expect(title.originalLanguage, 'Hindi');
      expect(title.dubLanguages, <String>['English', 'Tamil']);
    });

    test('unknown codes fall back to the payload language names', () {
      final TmdbTitleDetails details = _details(
        original: 'hi',
        spoken: <Map<String, dynamic>>[
          _spoken('hi', 'Hindi'),
          _spoken('xx', 'Klingon', englishName: 'Klingon'),
          _spoken('zz', 'Elvish', englishName: ''),
        ],
      );
      final MediaTitle title =
          mapTmdbDetailsToMediaTitle(_base(), details);

      expect(title.dubLanguages, containsAll(<String>['Klingon', 'Elvish']));
    });

    test('a title with only original language still badges movies', () {
      final MediaTitle title = mapTmdbTitle(
        TmdbTitle.fromJson(<String, dynamic>{
          'id': 501,
          'media_type': 'movie',
          'title': 'Language Fixture',
          'release_date': '2024-05-01',
          'original_language': 'ja',
        })!,
      );
      expect(title.originalLanguage, 'Japanese');
      expect(title.dubLanguages, isEmpty);
      expect(
        languagesFor(title, ContentType.movieTv),
        <String>['Japanese'],
      );
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Japanese'),
          'JAPANESE');
      // No English audio: an unavailable selection shows SUB, never a lie.
      expect(posterLanguageBadge(title, ContentType.movieTv, 'Hindi'), 'SUB');
      // Reading types stay untouched.
      expect(posterLanguageBadge(title, ContentType.manga, 'Hindi'), isNull);
      expect(languagesFor(title, ContentType.novel), isEmpty);
      expect(
        filterFacetValues(
          CatalogueEntry(contentType: ContentType.movieTv, title: title),
          FilterFacetId.audio,
        ),
        <String>{'Japanese'},
      );
    });
  });

  group('TMDB movie detail page', () {
    testWidgets('shows poster fallbacks and the real audio language picker',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final TmdbTitleDetails details = _details(
        original: 'hi',
        spoken: <Map<String, dynamic>>[
          _spoken('hi', 'Hindi'),
          _spoken('en', 'English'),
          _spoken('ta', 'Tamil'),
        ],
      );
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: _entryFromDetails(details),
            metadataBundle: tmdbBundle(details),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('detail-tmdb-movie-poster')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('detail-tmdb-movie-backdrop')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('detail-language')),
        findsOneWidget,
      );

      final Finder language =
          find.byKey(const ValueKey<String>('detail-language'));
      await tester.ensureVisible(language);
      await tester.pumpAndSettle();
      await tester.tap(language);
      await tester.pumpAndSettle();
      expect(find.text('Original'), findsWidgets);
      expect(find.text('Hindi'), findsWidgets);
      expect(find.text('Japanese'), findsNothing);
      expect(find.text('Tamil'), findsWidgets);

      await tester.tap(find.text('Tamil').last);
      await tester.pumpAndSettle();
      expect(
        settings.getPref<String>('detail.audio.tmdb-movie-501', ''),
        'Tamil',
      );
    });
  });
}
