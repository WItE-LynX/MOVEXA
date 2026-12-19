import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/library/library_models.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/catalogue/data/mock_library.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/library/my_list_screen.dart';

import 'test_harness.dart';

void main() {
  test('CR-09 schema 1 entries migrate with status and no loss', () async {
    final AppSettingsController settings = await testSettings(<String, Object>{
      'library_prefs.seeded': true,
      'library_prefs.entries': <String>[
        '{"titleId":"astra-vale","contentType":"anime","status":"watching",'
            '"addedAt":"2026-11-01T10:00:00.000"}',
      ],
    });

    expect(settings.isSaved('astra-vale'), isTrue);
    expect(settings.statusFor('astra-vale'), LibraryStatus.watching);
    expect(settings.statusesFor('astra-vale'), <LibraryStatus>[
      LibraryStatus.watching,
    ]);
    expect(settings.customListIdsFor('astra-vale'), isEmpty);

    final Map<String, Object?> envelope =
        jsonDecode(settings.createLocalBackup()) as Map<String, Object?>;
    expect(envelope['schema'], 2);
    final List<Object?> library = envelope['library']! as List<Object?>;
    final Map<String, Object?> entry = library.single! as Map<String, Object?>;
    expect(entry['status'], 'watching');
    expect(entry['statuses'], <String>['watching']);
  });

  test('CR-09 a schema 1 backup restores without custom lists', () async {
    final AppSettingsController settings = await testSettings();
    final String schema1 = jsonEncode(<String, Object?>{
      'app': 'MOVEXA',
      'schema': 1,
      'contentType': 'anime',
      'theme': <String, Object?>{'mode': 'dark', 'accent': 2},
      'library': <Map<String, Object?>>[
        <String, Object?>{
          'titleId': 'astra-vale',
          'contentType': 'anime',
          'status': 'completed',
          'addedAt': '2026-11-01T10:00:00.000',
        },
      ],
      'history': <Object?>[],
    });

    expect(settings.restoreLocalBackup(schema1), isTrue);
    expect(settings.contentType, ContentType.anime);
    expect(settings.statusFor('astra-vale'), LibraryStatus.completed);
    expect(settings.customLists, isEmpty);
  });

  test('CR-09 custom lists are per type and wrong-type ids are rejected',
      () async {
    final AppSettingsController settings = await testSettings();
    final CustomList anime =
        settings.createCustomList('Rewatch', ContentType.anime)!;
    expect(settings.createCustomList('rewatch', ContentType.anime), isNull);
    final CustomList manga =
        settings.createCustomList('Rewatch', ContentType.manga)!;
    expect(anime.id, isNot(manga.id));
    expect(settings.customListsFor(ContentType.anime).single.id, anime.id);
    expect(settings.customListsFor(ContentType.manga).single.id, manga.id);

    settings.setMemberships(
      'astra-vale',
      ContentType.anime,
      <LibraryStatus>{LibraryStatus.watching},
      <String>{anime.id},
    );
    expect(settings.customListIdsFor('astra-vale'), <String>{anime.id});
    expect(settings.statusesFor('astra-vale'), <LibraryStatus>[
      LibraryStatus.watching,
    ]);

    settings.setMemberships(
      'astra-vale',
      ContentType.anime,
      <LibraryStatus>{LibraryStatus.watching},
      <String>{manga.id},
    );
    expect(settings.customListIdsFor('astra-vale'), isEmpty);
    expect(settings.statusFor('astra-vale'), LibraryStatus.watching);
  });

  test('CR-09 deleting a list removes only that membership', () async {
    final AppSettingsController settings = await testSettings();
    final CustomList list =
        settings.createCustomList('Comfort', ContentType.movieTv)!;
    settings.setMemberships(
      'last-cartographer',
      ContentType.movieTv,
      <LibraryStatus>{},
      <String>{list.id},
    );
    settings.setMemberships(
      'midnight-transit',
      ContentType.movieTv,
      <LibraryStatus>{LibraryStatus.watching},
      <String>{list.id},
    );
    expect(settings.isSaved('last-cartographer'), isTrue);

    settings.deleteCustomList(list.id);
    expect(settings.isSaved('last-cartographer'), isFalse);
    expect(settings.isSaved('midnight-transit'), isTrue);
    expect(settings.statusFor('midnight-transit'), LibraryStatus.watching);
    expect(settings.customListIdsFor('midnight-transit'), isEmpty);
  });

  test('CR-09 schema 2 backup round-trips lists and multiple statuses',
      () async {
    final AppSettingsController settings = await testSettings();
    final CustomList list =
        settings.createCustomList('Comfort', ContentType.movieTv)!;
    settings.setMemberships(
      'last-cartographer',
      ContentType.movieTv,
      <LibraryStatus>{LibraryStatus.completed, LibraryStatus.watching},
      <String>{list.id},
    );
    final String envelope = settings.createLocalBackup();

    settings.deleteCustomList(list.id);
    expect(settings.customListIdsFor('last-cartographer'), isEmpty);
    expect(settings.restoreLocalBackup(envelope), isTrue);
    expect(settings.customLists.single.name, 'Comfort');
    expect(settings.customListIdsFor('last-cartographer'), <String>{list.id});
    expect(settings.statusesFor('last-cartographer'), <LibraryStatus>[
      LibraryStatus.watching,
      LibraryStatus.completed,
    ]);
  });

  testWidgets('CR-10 save sheet saves several lists and removes on empty',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('astra-vale')!;
    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('detail-list')));
    await tester.pumpAndSettle();
    expect(find.text('Save to list'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('save-list-watching')));
    await tester.tap(find.byKey(const ValueKey<String>('save-list-completed')));
    await tester.pump();
    final Finder confirm =
        find.byKey(const ValueKey<String>('save-list-confirm'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(settings.statusesFor('astra-vale'), <LibraryStatus>[
      LibraryStatus.watching,
      LibraryStatus.completed,
    ]);
    expect(find.textContaining('Saved to My List'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('detail-list')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('save-list-watching')));
    await tester.tap(find.byKey(const ValueKey<String>('save-list-completed')));
    await tester.pump();
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(settings.isSaved('astra-vale'), isFalse);
    expect(settings.recycleBin.single.entry.titleId, 'astra-vale');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-10 the save sheet can create a custom list',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    final CatalogueEntry entry = MockCatalogue.entryFor('ink-and-iron')!;
    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry), settings),
    );
    await tester.pumpAndSettle();

    final Finder listAction = find.byKey(const ValueKey<String>('detail-list'));
    await tester.ensureVisible(listAction);
    await tester.pumpAndSettle();
    await tester.tap(listAction);
    await tester.pumpAndSettle();
    final Finder newList = find.byKey(const ValueKey<String>('save-new-list'));
    await tester.ensureVisible(newList);
    await tester.tap(newList);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('list-name-field')),
      'Comfort read',
    );
    await tester.tap(find.byKey(const ValueKey<String>('list-name-confirm')));
    await tester.pumpAndSettle();

    final CustomList list = settings.customLists.single;
    expect(list.name, 'Comfort read');
    expect(list.contentType, ContentType.manga);
    expect(
      find.byKey(ValueKey<String>('save-custom-${list.id}')),
      findsOneWidget,
    );

    // A list created from the sheet starts checked.
    await tester.pump();
    final Finder confirm =
        find.byKey(const ValueKey<String>('save-list-confirm'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(settings.customListIdsFor('ink-and-iron'), <String>{list.id});
    expect(settings.statusesFor('ink-and-iron'), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'CR-09 All shows default lists only; a custom chip shows the rest',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setContentType(ContentType.anime);
    final CustomList list =
        settings.createCustomList('Rewatch', ContentType.anime)!;
    settings.setMemberships(
      'astra-vale',
      ContentType.anime,
      <LibraryStatus>{},
      <String>{list.id},
    );
    settings.setLibraryStatus(
      'neon-koi',
      ContentType.anime,
      LibraryStatus.planned,
    );

    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('poster-title-neon-koi')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-astra-vale')),
      findsNothing,
    );
    final Finder chip =
        find.byKey(ValueKey<String>('my-list-custom-${list.id}'));
    expect(chip, findsOneWidget);

    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('poster-title-astra-vale')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-neon-koi')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('CR-09 the type pill follows Home and the rating sort reorders',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileAdultMode(true);
    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(testApp(const MyListScreen(), settings));
    await tester.pumpAndSettle();

    final Finder lastTitle =
        find.byKey(const ValueKey<String>('poster-title-last-cartographer'));
    final Finder midnightTitle =
        find.byKey(const ValueKey<String>('poster-title-midnight-transit'));
    expect(lastTitle, findsOneWidget);
    expect(midnightTitle, findsOneWidget);
    final double midnightX = tester.getTopLeft(midnightTitle).dx;
    final double lastX = tester.getTopLeft(lastTitle).dx;
    expect(midnightX, lessThan(lastX));

    await tester.tap(find.byKey(const ValueKey<String>('my-list-more')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('my-list-sort-rating')),
    );
    await tester.pumpAndSettle();

    final double lastRatedX = tester.getTopLeft(lastTitle).dx;
    final double midnightRatedX = tester.getTopLeft(midnightTitle).dx;
    expect(lastRatedX, lessThan(midnightRatedX));

    settings.setContentType(ContentType.anime);
    await tester.pumpAndSettle();
    expect(lastTitle, findsNothing);
    expect(
      find.byKey(const ValueKey<String>('poster-title-neon-koi')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
