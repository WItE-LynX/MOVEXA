import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/network/network_images.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/anilist_queries.dart';
import 'package:movexa/features/metadata/data/metadata_mapping.dart';

import 'test_harness.dart';

AniListMedia media({
  int id = 21,
  String title = 'Fixture',
  String? type = 'ANIME',
  String? format = 'TV',
  int? episodes = 2,
  int? rank = 5,
  List<AniListTag> tags = const <AniListTag>[],
}) {
  return AniListMedia(
    id: id,
    title: AniListTitleNames(english: title, romaji: title),
    description: 'A synopsis from AniList.',
    coverImage: const AniListImage(medium: 'https://s4.anilist.co/cover.jpg'),
    bannerImage: 'https://s4.anilist.co/banner.jpg',
    type: type,
    format: format,
    status: 'RELEASING',
    season: 'WINTER',
    seasonYear: 2026,
    startDate: const AniListDate(year: 2026, month: 1, day: 9),
    endDate: const AniListDate(year: 2026, month: 3, day: 27),
    episodes: episodes,
    chapters: type == 'MANGA' ? 40 : null,
    volumes: type == 'MANGA' ? 4 : null,
    duration: 24,
    countryOfOrigin: 'JP',
    source: 'ORIGINAL',
    averageScore: 87,
    popularity: 12345,
    favourites: 678,
    rank: rank,
    genres: const <String>['Action', 'Fantasy'],
    tags: tags,
    studios: const <AniListStudio>[
      AniListStudio(id: 1, name: 'Studio Fixture'),
    ],
    synonyms: const <String>['Fixture Alternate'],
    externalLinks: const <AniListExternalLink>[
      AniListExternalLink(
        url: 'https://example.com/fixture',
        site: 'Official Site',
        type: 'INFO',
      ),
    ],
    characters: const <AniListCharacter>[
      AniListCharacter(
        id: 101,
        name: 'Aster',
        image: 'https://s4.anilist.co/aster.jpg',
        role: 'MAIN',
        voiceActors: <AniListVoiceActor>[
          AniListVoiceActor(
            id: 201,
            name: 'Mina Vo',
            language: 'Japanese',
          ),
        ],
      ),
      AniListCharacter(
        id: 102,
        name: 'Bram',
        role: 'SUPPORTING',
      ),
    ],
    staff: const <AniListStaff>[
      AniListStaff(id: 301, name: 'Kai Director', role: 'Director'),
    ],
  );
}

TitleMetadataBundle bundle(AniListMedia primary) {
  return TitleMetadataBundle(
    media: primary,
    cast: primary.characters,
    staff: primary.staff,
    relations: const <AniListRelation>[
      AniListRelation(
        relationType: 'SEQUEL',
        media: AniListMedia(
          id: 22,
          title: AniListTitleNames(english: 'Sequel Fixture'),
          type: 'ANIME',
          format: 'TV',
          seasonYear: 2027,
        ),
      ),
    ],
    recommendations: const <AniListMedia>[
      AniListMedia(
        id: 23,
        title: AniListTitleNames(english: 'Recommended Fixture'),
        type: 'ANIME',
        format: 'TV',
      ),
    ],
    streamingEpisodes: const <AniListStreamingEpisode>[
      AniListStreamingEpisode(
        title: 'Episode 1 · The Arrival',
        site: 'Crunchyroll',
        thumbnail: 'https://s4.anilist.co/ep1.jpg',
      ),
      AniListStreamingEpisode(
        title: 'Episode 2 · The Crossing',
        site: 'Crunchyroll',
      ),
    ],
    externalLinks: primary.externalLinks,
  );
}

CatalogueEntry entryFor(AniListMedia primary) {
  return CatalogueEntry(
    contentType: contentTypeForAniListMedia(primary),
    title: mapAniListMedia(primary, contentType: ContentType.anime),
  );
}

void main() {
  test('detail queries ask for rankings; the lean Home query does not', () {
    final String home = AniListQueries.home(ContentType.anime);
    // CR-63: nine aliases with the full detail fields exceeded AniList's
    // 500-point complexity limit (702), so the live Home request was rejected.
    expect(home, isNot(contains('rankings {')));
    expect(home, isNot(contains(' favourites rank ')));
    final String details = AniListQueries.details;
    expect(details, contains('rankings {'));
  });

  test('the best ranking becomes the single rank row', () {
    final AniListMedia parsed = AniListMedia.fromJson(<String, dynamic>{
      'id': 21,
      'rankings': <Object?>[
        <String, dynamic>{'rank': 42, 'type': 'POPULAR', 'allTime': true},
        <String, dynamic>{'rank': 7, 'type': 'RATED', 'allTime': false},
      ],
    });
    expect(parsed.rank, 7);
  });

  group('CR-51 sections', () {
    testWidgets('episodes use real listings, language and season chips',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media(
        tags: const <AniListTag>[
          AniListTag(name: 'Shounen', rank: 90),
          AniListTag(name: 'Hidden Twist', isMediaSpoiler: true),
        ],
      );
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Episode 1 · The Arrival'), findsOneWidget);
      expect(find.textContaining('Crunchyroll'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('detail-language')),
        findsOneWidget,
      );
      expect(find.text('Season 1'), findsOneWidget);
      final Finder seasons =
          find.byKey(const ValueKey<String>('detail-seasons'));
      expect(seasons, findsOneWidget);

      await tester.scrollUntilVisible(
        seasons,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(seasons);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Season 2').last);
      await tester.pumpAndSettle();
      expect(find.text('Sequel Fixture'), findsWidgets);
    });

    testWidgets('cast renders characters, voice actors and staff',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
            initialTab: 2,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cast · 2'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('detail-cast-101')),
          findsOneWidget);
      expect(find.text('Aster'), findsOneWidget);
      expect(find.textContaining('VA · Mina Vo'), findsOneWidget);
      expect(find.text('Staff'), findsOneWidget);
      expect(find.textContaining('Kai Director'), findsOneWidget);
    });

    testWidgets('relations and recommendations expose labelled cards',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
            initialTab: 3,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Relations · 1'), findsOneWidget);
      expect(find.textContaining('Sequel'), findsWidgets);
      expect(find.text('Sequel Fixture'), findsOneWidget);
      expect(find.text('More like this'), findsOneWidget);
      expect(find.text('Recommended Fixture'), findsOneWidget);
    });

    testWidgets('details show ranks, studios, spoiler tags and links',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media(
        tags: const <AniListTag>[
          AniListTag(name: 'Shounen', rank: 90),
          AniListTag(name: 'Hidden Twist', isMediaSpoiler: true),
        ],
      );
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
            initialTab: 4,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('#5'), findsOneWidget);
      expect(find.text('12345'), findsOneWidget);
      expect(find.textContaining('Studio Fixture'), findsOneWidget);
      expect(find.text('Hidden Twist'), findsNothing);
      final Finder spoilerButton =
          find.byKey(const ValueKey<String>('detail-spoiler-tags'));
      await tester.scrollUntilVisible(
        spoilerButton,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(spoilerButton);
      await tester.pumpAndSettle();
      expect(find.text('Hidden Twist'), findsOneWidget);
      expect(find.text('Official Site'), findsOneWidget);
      expect(find.text('Metadata provided by AniList.'), findsOneWidget);
    });

    testWidgets('cast voice-language filter stays inside the horizontal rail',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<AniListCharacter> cast = <AniListCharacter>[
        const AniListCharacter(
          id: 401,
          name: 'Japanese Voice',
          role: 'MAIN',
          voiceActors: <AniListVoiceActor>[
            AniListVoiceActor(id: 1, name: 'Aoi', language: 'Japanese'),
          ],
        ),
        const AniListCharacter(
          id: 402,
          name: 'English Voice',
          role: 'MAIN',
          voiceActors: <AniListVoiceActor>[
            AniListVoiceActor(id: 2, name: 'Alex', language: 'English'),
          ],
        ),
        for (int index = 3; index < 10; index++)
          AniListCharacter(
            id: 400 + index,
            name: 'Extra $index',
            role: 'SUPPORTING',
          ),
      ];
      final AniListMedia primary = media();
      final TitleMetadataBundle data = TitleMetadataBundle(
        media: primary,
        cast: cast,
        relations: bundle(primary).relations,
        recommendations: bundle(primary).recommendations,
        streamingEpisodes: bundle(primary).streamingEpisodes,
        externalLinks: primary.externalLinks,
      );
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: data,
            initialTab: 2,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('detail-cast-language')),
        findsOneWidget,
      );
      final Finder dropdown =
          find.byKey(const ValueKey<String>('detail-cast-language'));
      await tester.scrollUntilVisible(
        dropdown,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(find.text('English Voice'), findsOneWidget);
      expect(find.text('Japanese Voice'), findsNothing);

      expect(
        find.byKey(const ValueKey<String>('detail-cast-rail')),
        findsOneWidget,
      );
      expect(find.text('Extra 3'), findsNothing);
      expect(find.text('See all'), findsNothing);
    });

    testWidgets('episode expansion, sort and next unwatched stay data-driven',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media(episodes: 2);
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Next unwatched · Episode 1'), findsOneWidget);
      final Finder expand = find.byKey(
        const ValueKey<String>('detail-unit-1-expand'),
      );
      await tester.scrollUntilVisible(
        expand,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(find.textContaining('no per-episode synopsis'), findsOneWidget);
      final double firstY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('detail-unit-1')))
          .dy;
      final double secondY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('detail-unit-2')))
          .dy;
      expect(secondY, greaterThan(firstY));
      final Finder sort =
          find.byKey(const ValueKey<String>('detail-episodes-sort'));
      await tester.ensureVisible(sort);
      await tester.pumpAndSettle();
      await tester.tap(sort);
      await tester.pumpAndSettle();
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey<String>('detail-unit-2')))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey<String>('detail-unit-1')))
              .dy,
        ),
      );
    });

    testWidgets('official AniList episode rows start source playback',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final AniListMedia primary = media(episodes: 2);
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: bundle(primary),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      final Finder row = find.byKey(
        const ValueKey<String>('detail-unit-1'),
      );
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(find.text('No source installed'), findsOneWidget);
      expect(find.textContaining('browser only'), findsNothing);
    });

    testWidgets('local languages and chapter rows come from catalogue data',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: CatalogueEntry(
              contentType: ContentType.manga,
              title: const MediaTitle(
                id: 'local-manga',
                title: 'Local Manga',
                tagline: '',
                synopsis: '',
                type: 'Manga',
                year: 2025,
                rating: 8,
                genres: <String>['Action'],
                artIndex: 1,
                episodes: 4,
                translationLanguages: <String>['English', 'French'],
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('detail-language')),
          findsOneWidget);
      expect(find.text('Chapter 1'), findsOneWidget);
      expect(find.text('4 Chapters · all loaded'), findsOneWidget);
    });

    testWidgets('offline AniList detail keeps a retry note',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: CatalogueEntry(
              contentType: ContentType.anime,
              title: MediaTitle(
                id: 'anilist-999',
                title: 'Offline Fixture',
                tagline: '',
                synopsis: '',
                type: 'TV',
                year: 2026,
                rating: 8,
                genres: const <String>['Action'],
                artIndex: 0,
              ),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
          find.textContaining('Live metadata is unavailable'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('detail-metadata-retry')),
          findsOneWidget);
    });

    testWidgets('franchise pills list sequels across loaded relations',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      AniListMedia season(
        int id,
        String title, {
        String type = 'ANIME',
        String? format = 'TV',
        int? year,
      }) {
        return AniListMedia(
          id: id,
          title: AniListTitleNames(english: title, romaji: title),
          coverImage: AniListImage(
            medium: 'https://s4.anilist.co/cover$id.jpg',
          ),
          type: type,
          format: format,
          seasonYear: year,
        );
      }

      final AniListMedia naruto = season(20, 'Naruto', year: 2002);
      final AniListMedia shippuden =
          season(1735, 'Naruto Shippuden', year: 2007);
      final AniListMedia boruto = season(97938, 'Boruto', year: 2017);
      final AniListMedia movie =
          season(500, 'Naruto Movie', format: 'MOVIE', year: 2004);
      final AniListMedia manga =
          season(600, 'Naruto Manga', type: 'MANGA', format: 'MANGA');
      final TitleMetadataBundle narutoBundle = TitleMetadataBundle(
        media: naruto,
        relations: <AniListRelation>[
          AniListRelation(relationType: 'SEQUEL', media: shippuden),
          AniListRelation(relationType: 'SIDE_STORY', media: movie),
          AniListRelation(relationType: 'SOURCE', media: manga),
        ],
        streamingEpisodes: const <AniListStreamingEpisode>[
          AniListStreamingEpisode(title: 'Episode 1', site: 'Crunchyroll'),
        ],
      );
      final TitleMetadataBundle shippudenBundle = TitleMetadataBundle(
        media: shippuden,
        relations: <AniListRelation>[
          AniListRelation(relationType: 'PREQUEL', media: naruto),
          AniListRelation(relationType: 'SEQUEL', media: boruto),
        ],
      );
      final List<String> requested = <String>[];

      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(naruto),
            metadataBundle: narutoBundle,
            franchiseLoader: (String id) async {
              requested.add(id);
              return id == 'anilist-1735' ? shippudenBundle : null;
            },
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('detail-franchise-pills')),
          findsOneWidget);
      expect(requested, contains('anilist-1735'));
      final Finder current =
          find.byKey(const ValueKey<String>('detail-franchise-pill-20'));
      final Finder sequel =
          find.byKey(const ValueKey<String>('detail-franchise-pill-1735'));
      expect(current, findsOneWidget);
      expect(sequel, findsOneWidget);
      expect(tester.widget<ChoiceChip>(current).selected, isTrue);
      expect(tester.widget<ChoiceChip>(sequel).selected, isFalse);
      final Finder borutoPill =
          find.byKey(const ValueKey<String>('detail-franchise-pill-97938'));
      if (borutoPill.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          borutoPill,
          100,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey<String>('detail-franchise-pills')),
            matching: find.byType(Scrollable),
          ),
        );
      }
      expect(borutoPill, findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('detail-franchise-pill-500')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('detail-franchise-pill-600')),
        findsNothing,
      );

      await tester.ensureVisible(sequel);
      await tester.tap(sequel);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('detail-franchise-pills')),
        findsNothing,
      );
      expect(find.text('Naruto Shippuden'), findsWidgets);
    });

    testWidgets('episode rows load third-party stills and gate allowlisted ones',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final bool Function() previousGate = NetworkImageGate.allowed;
      addTearDown(() => NetworkImageGate.isAllowed = previousGate);
      NetworkImageGate.isAllowed = () => false;

      final AniListMedia primary = media(episodes: 2);
      final TitleMetadataBundle data = TitleMetadataBundle(
        media: primary,
        cast: primary.characters,
        staff: primary.staff,
        relations: bundle(primary).relations,
        recommendations: bundle(primary).recommendations,
        streamingEpisodes: const <AniListStreamingEpisode>[
          AniListStreamingEpisode(
            title: 'Episode 1',
            site: 'Crunchyroll',
            thumbnail: 'https://img1.ak.crunchyroll.com/still1.jpg',
          ),
          AniListStreamingEpisode(title: 'Episode 2', site: 'Crunchyroll'),
        ],
        externalLinks: primary.externalLinks,
      );

      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: data,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      final Finder row1 = find.byKey(const ValueKey<String>('detail-unit-1'));
      await tester.scrollUntilVisible(
        row1,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: row1,
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is Image &&
                _providerUrl(widget.image) ==
                    'https://img1.ak.crunchyroll.com/still1.jpg',
          ),
        ),
        findsOneWidget,
      );

      // Episode 2 falls back to the series banner, which is allowlisted and
      // therefore stays blocked while the image gate is closed.
      final Finder row2 = find.byKey(const ValueKey<String>('detail-unit-2'));
      await tester.scrollUntilVisible(
        row2,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row2, matching: find.byType(Image)),
        findsNothing,
      );

      NetworkImageGate.isAllowed = () => true;
      await tester.pumpWidget(
        testApp(
          TitleDetailScreen(
            entry: entryFor(primary),
            metadataBundle: data,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      final Finder row2Open =
          find.byKey(const ValueKey<String>('detail-unit-2'));
      await tester.scrollUntilVisible(
        row2Open,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: row2Open,
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is Image &&
                _providerUrl(widget.image) ==
                    'https://s4.anilist.co/banner.jpg',
          ),
        ),
        findsOneWidget,
      );
    });
  });
}

String? _providerUrl(ImageProvider<Object>? provider) {
  if (provider is ResizeImage) return _providerUrl(provider.imageProvider);
  if (provider is NetworkImage) return provider.url;
  return null;
}
