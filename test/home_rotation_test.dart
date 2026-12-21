import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/content/rail_catalogue.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/home/widgets/content_row.dart';

import 'test_harness.dart';

List<String> _ids(Iterable<MediaTitle> titles) =>
    titles.map((MediaTitle title) => title.id).toList();

void main() {
  final DateTime dayA = DateTime(2026, 12, 21, 9);
  final DateTime dayALate = DateTime(2026, 12, 21, 23, 45);
  final DateTime dayB = dayA.add(const Duration(days: kHomeRotationDays));

  setUp(RailFilterStore.reset);
  tearDown(RailFilterStore.reset);

  test('rotation stays stable within a 3-day period and changes next period',
      () {
    final List<MediaTitle> pool = MockCatalogue.forType(ContentType.movieTv);
    expect(homeRotationPeriod(dayA), homeRotationPeriod(dayALate));
    expect(homeRotationPeriod(dayB), isNot(homeRotationPeriod(dayA)));

    final List<MediaTitle> first = rotateHomeRailTitles(
      pool,
      seed: 'local:movieTv:nowPlaying:all:rail',
      now: dayA,
    );
    final List<MediaTitle> laterSameDay = rotateHomeRailTitles(
      pool,
      seed: 'local:movieTv:nowPlaying:all:rail',
      now: dayALate,
    );
    final List<MediaTitle> nextPeriod = rotateHomeRailTitles(
      pool,
      seed: 'local:movieTv:nowPlaying:all:rail',
      now: dayB,
    );

    expect(_ids(laterSameDay), _ids(first));
    expect(_ids(nextPeriod), isNot(_ids(first)));
    expect(first.length, kHomeRotationLimit);
    // Every title still comes from the rail's own pool.
    final Set<String> poolIds = _ids(pool).toSet();
    expect(_ids(first).every(poolIds.contains), isTrue);
  });

  test('every rail and chip rotates only inside its own filtered pool', () {
    int checkedPools = 0;
    for (final ContentType type in ContentType.values) {
      final List<MediaTitle> pool = MockCatalogue.forType(type);
      for (final RailDefinition rail in homeRailsFor(type)) {
        final List<MediaTitle> base =
            railTitlesFor(type, rail.id, pool, now: dayA);
        final String allSeed = 'local:${type.name}:${rail.id}:all:rail';
        final List<MediaTitle> allA = rotateHomeRailTitles(
          base,
          seed: allSeed,
          sort: rail.sort,
          now: dayA,
        );
        expect(
          allA.length,
          base.length < kHomeRotationLimit
              ? base.length
              : kHomeRotationLimit,
          reason: '${type.name}:${rail.id} length',
        );
        for (final MediaTitle title in allA) {
          expect(
            rail.base.matches(title, now: dayA),
            isTrue,
            reason: '${type.name}:${rail.id} leaked ${title.title}',
          );
          expect(
            base.any((MediaTitle item) => item.id == title.id),
            isTrue,
            reason: '${type.name}:${rail.id} leaked ${title.title}',
          );
        }
        if (base.length > 1) {
          final List<MediaTitle> allB = rotateHomeRailTitles(
            base,
            seed: allSeed,
            sort: rail.sort,
            now: dayB,
          );
          expect(
            _ids(allB),
            isNot(_ids(allA)),
            reason: '${type.name}:${rail.id} did not rotate',
          );
        }
        checkedPools++;

        for (final RailChip chip in rail.chips) {
          final List<MediaTitle> filtered = base
              .where((MediaTitle title) => chip.matches(title, now: dayA))
              .toList();
          if (filtered.isEmpty) continue;
          final String seed =
              'local:${type.name}:${rail.id}:${chip.id}:rail';
          final List<MediaTitle> chipA = rotateHomeRailTitles(
            filtered,
            seed: seed,
            sort: rail.sort,
            now: dayA,
          );
          final List<MediaTitle> chipSameDay = rotateHomeRailTitles(
            filtered,
            seed: seed,
            sort: rail.sort,
            now: dayALate,
          );
          final List<MediaTitle> chipB = rotateHomeRailTitles(
            filtered,
            seed: seed,
            sort: rail.sort,
            now: dayB,
          );
          expect(_ids(chipSameDay), _ids(chipA));
          for (final MediaTitle title in chipA) {
            expect(
              chip.matches(title, now: dayA),
              isTrue,
              reason:
                  '${type.name}:${rail.id}:${chip.id} leaked ${title.title}',
            );
          }
          if (filtered.length > 1) {
            expect(
              _ids(chipB),
              isNot(_ids(chipA)),
              reason:
                  '${type.name}:${rail.id}:${chip.id} did not rotate',
            );
          }
          checkedPools++;
        }
      }
    }
    expect(checkedPools, greaterThan(80));
  });

  test('rated rails only rotate inside their top-ranked pool cap', () {
    final List<MediaTitle> pool = MockCatalogue.forType(ContentType.anime);
    final List<MediaTitle> base = railTitlesFor(
      ContentType.anime,
      'topRated',
      pool,
      now: dayA,
    );
    final List<MediaTitle> top = base.take(kHomeRotationPoolCap).toList();
    final Set<String> topIds = _ids(top).toSet();
    for (int cycle = 0; cycle < 12; cycle++) {
      final List<MediaTitle> rotated = rotateHomeRailTitles(
        base,
        seed: 'local:anime:topRated:all:rail',
        sort: RailSort.rating,
        now: dayA.add(Duration(days: kHomeRotationDays * cycle)),
      );
      expect(_ids(rotated).every(topIds.contains), isTrue);
      // The window keeps the rail's own highest-first order.
      final List<double> ratings =
          rotated.map((MediaTitle title) => title.rating).toList();
      for (int i = 1; i < ratings.length; i++) {
        expect(ratings[i - 1], greaterThanOrEqualTo(ratings[i]));
      }
    }
  });

  testWidgets('Home Classic Anime row rotates after 3 days with classics only',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.anime);
    const Key homeScroll = ValueKey<String>('home-scroll');
    const Key seeAllClassic =
        ValueKey<String>('see-all-classicAnime');

    Future<List<String>> classicRowIds(DateTime now) async {
      await tester.pumpWidget(
        testApp(HomeScreen(clock: () => now), settings),
      );
      await pumpFrames(tester);
      await scrollUntilFound(tester, find.byKey(seeAllClassic), homeScroll);
      final ContentRow row = tester
          .widgetList<ContentRow>(find.byType(ContentRow))
          .firstWhere((ContentRow widget) => widget.row.id == 'classicAnime');
      expect(row.row.items, isNotEmpty);
      final RailDefinition rail =
          railById(ContentType.anime, 'classicAnime')!;
      for (final HomeRowItem item in row.row.items) {
        final MediaTitle title = item.title;
        expect(title.year, inInclusiveRange(1990, 2019));
        expect(rail.base.matches(title, now: now), isTrue);
      }
      final List<String> ids = row.row.items
          .map((HomeRowItem item) => item.title.id)
          .toList();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      return ids;
    }

    final List<String> idsA = await classicRowIds(dayA);
    final List<String> idsB = await classicRowIds(dayB);
    expect(idsB, isNot(idsA));
  });
}
