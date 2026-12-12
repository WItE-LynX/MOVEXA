import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/title_language.dart';
import 'package:movexa/core/navigation/app_route.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/core/ui/shell_dock.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/hero_carousel.dart';

import 'test_harness.dart';

MediaTitle _title({
  required String type,
  String origin = 'Japan',
  List<String> dub = const <String>['Japanese'],
  List<String> subtitles = const <String>['English'],
  List<String> translations = const <String>['English'],
}) {
  return MediaTitle(
    id: 'fixture',
    title: 'Fixture',
    tagline: 'tagline',
    synopsis: 'synopsis',
    type: type,
    year: 2025,
    rating: 8,
    genres: const <String>['Drama'],
    artIndex: 0,
    origin: origin,
    dubLanguages: dub,
    subtitleLanguages: subtitles,
    translationLanguages: translations,
  );
}

void main() {
  test('CR-38 every type has at least 40 original, validated titles', () {
    final Set<String> ids = <String>{};
    for (final ContentType type in ContentType.values) {
      final List<MediaTitle> titles = MockCatalogue.forType(type);
      expect(titles.length, greaterThanOrEqualTo(40), reason: type.name);
      for (final MediaTitle title in titles) {
        expect(title.id.trim(), isNotEmpty);
        expect(ids.add(title.id), isTrue, reason: 'duplicate ${title.id}');
        expect(title.title.trim(), isNotEmpty);
        expect(title.format.trim(), isNotEmpty, reason: title.id);
        expect(title.origin.trim(), isNotEmpty, reason: title.id);
        expect(title.genres, isNotEmpty, reason: title.id);
        expect(title.year, inInclusiveRange(1990, 2030), reason: title.id);
        expect(title.rating, inInclusiveRange(0, 10), reason: title.id);
        if (type.isReading) {
          expect(title.kind, isNotEmpty, reason: title.id);
          expect(title.translationLanguages, isNotEmpty, reason: title.id);
          expect(title.dubLanguages, isEmpty, reason: title.id);
        } else {
          expect(
            title.dubLanguages.isNotEmpty || title.subtitleLanguages.isNotEmpty,
            isTrue,
            reason: title.id,
          );
        }
      }
    }
  });

  test('CR-38 origin rules never contradict the title kind', () {
    final Map<String, Set<String>> allowed = <String, Set<String>>{
      'Anime (Japan)': <String>{'Japan'},
      'Donghua (China)': <String>{'China'},
      'Korean animation': <String>{'South Korea'},
      'Western animation': <String>{
        'United States',
        'United Kingdom',
        'France',
        'Canada',
        'Germany',
      },
      'Manga': <String>{'Japan'},
      'Manhwa': <String>{'South Korea'},
      'Manhua': <String>{'China'},
      'Comics': <String>{'United States', 'United Kingdom', 'France'},
      'Webcomic': <String>{
        'United States',
        'United Kingdom',
        'Canada',
        'Brazil',
      },
      'Webtoon': <String>{'South Korea'},
      'Light novel': <String>{'Japan'},
      'Web novel': <String>{
        'United States',
        'United Kingdom',
        'Canada',
        'India',
      },
      'Chinese web novel': <String>{'China'},
      'Korean novel': <String>{'South Korea'},
      'Western fiction': <String>{
        'United States',
        'United Kingdom',
        'Canada',
        'France',
        'Germany',
      },
    };
    for (final ContentType type in ContentType.values) {
      if (type == ContentType.movieTv) continue;
      for (final MediaTitle title in MockCatalogue.forType(type)) {
        final Set<String>? origins = allowed[title.kind];
        expect(origins, isNotNull, reason: '${title.id} kind ${title.kind}');
        expect(
          origins,
          contains(title.origin),
          reason: '${title.id}: ${title.kind} cannot be ${title.origin}',
        );
      }
    }
  });

  test('CR-38/39 every facet and format has real catalogue results', () {
    final Set<String> animeFormats = <String>{
      for (final MediaTitle title in MockCatalogue.forType(ContentType.anime))
        title.format,
    };
    expect(
      animeFormats,
      containsAll(<String>['TV', 'Movie', 'OVA', 'ONA', 'Special']),
    );
    expect(
      <String>{
        for (final MediaTitle title in MockCatalogue.forType(ContentType.anime))
          title.kind,
      },
      containsAll(<String>[
        'Anime (Japan)',
        'Donghua (China)',
        'Korean animation',
        'Western animation',
      ]),
    );
    expect(
      <String>{
        for (final MediaTitle title in MockCatalogue.forType(ContentType.anime))
          title.status,
      },
      containsAll(<String>['Airing', 'Finished', 'Upcoming']),
    );

    final List<MediaTitle> movies = MockCatalogue.forType(ContentType.movieTv);
    expect(
      <String>{for (final MediaTitle title in movies) title.format},
      containsAll(<String>['Movie', 'Series']),
    );
    for (final String origin in <String>[
      'United States',
      'United Kingdom',
      'India',
      'South Korea',
      'Japan',
      'China',
      'Thailand',
      'Spain',
      'France',
      'Germany',
      'Turkey',
    ]) {
      expect(
        movies.any((MediaTitle title) => title.origin == origin),
        isTrue,
        reason: origin,
      );
    }

    final List<MediaTitle> manga = MockCatalogue.forType(ContentType.manga);
    expect(
      <String>{for (final MediaTitle title in manga) title.kind},
      containsAll(<String>[
        'Manga',
        'Manhwa',
        'Manhua',
        'Comics',
        'Webcomic',
        'Webtoon',
      ]),
    );
    expect(
      <String>{for (final MediaTitle title in manga) title.colour},
      containsAll(<String>['Black and white', 'Full colour']),
    );
    expect(
      <String>{for (final MediaTitle title in manga) title.status},
      containsAll(<String>['Ongoing', 'Completed', 'Hiatus']),
    );
    expect(
      <String>{for (final MediaTitle title in manga) title.demographic},
      containsAll(<String>['Shonen', 'Shojo', 'Seinen', 'Josei', 'All ages']),
    );

    expect(
      <String>{
        for (final MediaTitle title in MockCatalogue.forType(ContentType.novel))
          title.kind,
      },
      containsAll(<String>[
        'Light novel',
        'Web novel',
        'Chinese web novel',
        'Korean novel',
        'Western fiction',
      ]),
    );
  });

  test('CR-38 language badges are watching-only and real, titles stay plain',
      () {
    final MediaTitle anime = _title(type: 'TV');
    final MediaTitle manga =
        _title(type: 'Manga', translations: <String>['English']);
    final MediaTitle novel =
        _title(type: 'Novel', translations: <String>['Hindi']);

    expect(
        posterLanguageBadge(anime, ContentType.anime, 'Japanese'), 'JAPANESE');
    expect(posterLanguageBadge(anime, ContentType.anime, 'Hindi'), 'DUB');
    // Content language is a badge preference, never a title suffix.
    expect(titleWithLanguage(anime, ContentType.anime, 'Japanese'), 'Fixture');
    expect(titleWithLanguage(anime, ContentType.anime, 'Hindi'), 'Fixture');

    expect(posterLanguageBadge(manga, ContentType.manga, 'English'), isNull);
    expect(posterLanguageBadge(novel, ContentType.novel, 'Hindi'), isNull);
    // Every watching catalogue poster keeps a truthful badge even when no
    // installed source has been scanned for it yet.
    for (final CatalogueEntry entry in MockCatalogue.visibleAll()) {
      if (entry.contentType.isReading) continue;
      expect(
        posterLanguageBadge(entry.title, entry.contentType, 'English'),
        isNotNull,
        reason: entry.id,
      );
    }
    expect(titleWithLanguage(manga, ContentType.manga, 'English'), 'Fixture');
    expect(languagesFor(manga, ContentType.manga), isEmpty);
    expect(languagesFor(novel, ContentType.novel), isEmpty);
  });

  testWidgets('quick tiles sit inside the taller hero band',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const HomeScreen(), settings));
    await tester.pumpAndSettle();

    final double heroHeight = tester.getSize(find.byType(HeroCarousel)).height;
    final double screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(
      heroHeight / screenHeight,
      closeTo(AppSizes.heroHeightFraction, 0.01),
    );
    final double heroTop = tester.getTopLeft(find.byType(HeroCarousel)).dy;
    final double heroBottom = heroTop + heroHeight;
    final double tileTop = tester
        .getTopLeft(find.byKey(const ValueKey<String>('quick-schedule')))
        .dy;
    final double tileBottom = tester
        .getBottomLeft(find.byKey(const ValueKey<String>('quick-schedule')))
        .dy;
    expect(tileTop, greaterThan(heroBottom - AppSizes.heroQuickActionsBand));
    expect(tileBottom, lessThanOrEqualTo(heroBottom));
  });

  testWidgets('CR-72 dock shows Sources and no balance badge',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: AppSizes.dockHeight,
              child: ShellDock(
                selectedId: 'sources',
                onSelect: (DockTabInfo tab) {},
                onMenu: () {},
              ),
            ),
          ),
        ),
        settings,
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('dock-sources')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-tokens')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('dock-tokens-badge')),
      findsNothing,
    );
  });
}
