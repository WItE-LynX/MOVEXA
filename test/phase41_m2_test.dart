import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/catalogue/data/mock_library.dart';
import 'package:movexa/features/detail/person_screen.dart';
import 'package:movexa/features/detail/title_detail_screen.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/library/my_list_screen.dart';
import 'package:movexa/features/library/recycle_bin_screen.dart';
import 'package:movexa/features/profiles/edit_profile_screen.dart';
import 'package:movexa/features/profiles/profile_home_screen.dart';
import 'package:movexa/features/profiles/profile_image_service.dart';

import 'test_harness.dart';

Future<void> _pumpEditor(
  WidgetTester tester,
  AppSettingsController settings, {
  ProfileImagePicker? picker,
}) async {
  await tester.pumpWidget(
    testApp(
      Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const ValueKey<String>('open-editor'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditProfileScreen(
                    imagePicker:
                        picker ?? (ProfileImageKind kind) async => null,
                  ),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
      settings,
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-editor')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('S38 shows live profile stats and the Kids badge',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileName('Nova');
    settings.setProfileBio('Local profile');
    await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('profile-home-screen')),
      findsOneWidget,
    );
    expect(find.text('Nova'), findsWidgets);
    expect(find.text('Local profile'), findsOneWidget);
    expect(find.text('Kids Mode'), findsNothing);

    Finder stat(String id) => find.byKey(ValueKey<String>('profile-stat-$id'));
    expect(
      find.descendant(of: stat('myList'), matching: find.text('6')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stat('inProgress'), matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stat('completed'), matching: find.text('2')),
      findsOneWidget,
    );

    settings.setProfileAdultMode(true);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: stat('myList'), matching: find.text('8')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stat('inProgress'), matching: find.text('3')),
      findsOneWidget,
    );

    settings.setProfileKidsMode(true);
    await tester.pumpAndSettle();
    expect(find.text('Kids Mode'), findsOneWidget);
    expect(
      find.descendant(of: stat('myList'), matching: find.text('6')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stat('inProgress'), matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('S38 name opens S90 and saved values return to the tab',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfileHomeScreen(), settings));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('profile-name')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('edit-profile-screen')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-name')),
      'Rin',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-bio')),
      'Reading after midnight',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-save')));
    await tester.pumpAndSettle();

    expect(settings.profileName, 'Rin');
    expect(settings.profileBio, 'Reading after midnight');
    expect(find.text('Rin'), findsWidgets);
    expect(find.text('Reading after midnight'), findsOneWidget);
  });

  testWidgets(
      'S90 validates the name, picks local pictures and saves Kids Mode',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _pumpEditor(
      tester,
      settings,
      picker: (ProfileImageKind kind) async => kind == ProfileImageKind.avatar
          ? '/tmp/avatar.jpg'
          : '/tmp/cover.jpg',
    );

    final Finder save = find.byKey(const ValueKey<String>('edit-profile-save'));
    expect(tester.widget<TextButton>(save).onPressed, isNull);
    expect(find.text('3/24'), findsOneWidget);
    expect(find.text('0/160'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-name')),
      '',
    );
    await tester.pump();
    expect(tester.widget<TextButton>(save).onPressed, isNull);
    expect(find.text('Enter 1–24 characters'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-name')),
      'Nova',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-bio')),
      'A local bio',
    );
    await tester.pump();
    expect(find.text('4/24'), findsOneWidget);
    expect(find.text('11/160'), findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('edit-profile-choose-avatar')));
    await tester.pumpAndSettle();
    await tester
        .tap(find.byKey(const ValueKey<String>('edit-profile-choose-cover')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-kids')));
    await tester.pump();
    expect(tester.widget<TextButton>(save).onPressed, isNotNull);

    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(settings.profileName, 'Nova');
    expect(settings.profileBio, 'A local bio');
    expect(settings.profileAvatarPath, '/tmp/avatar.jpg');
    expect(settings.profileCoverPath, '/tmp/cover.jpg');
    expect(settings.profileKidsMode, isTrue);
    expect(find.byKey(const ValueKey<String>('open-editor')), findsOneWidget);
  });

  testWidgets('S90 back asks before discarding and the lock stays gated',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await _pumpEditor(tester, settings);

    await tester.enterText(
      find.byKey(const ValueKey<String>('edit-profile-name')),
      'Changed',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-back')));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('edit-profile-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('open-editor')), findsOneWidget);
    expect(settings.profileName, 'You');

    await tester.tap(find.byKey(const ValueKey<String>('open-editor')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('edit-profile-lock')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-lock')));
    await tester.pumpAndSettle();
    expect(find.textContaining('PIN policy'), findsOneWidget);
    expect(find.text('Not available in this build'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  });

  testWidgets('S90 removes a cover and restores the placeholder',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setProfileCoverPath('/tmp/old-cover.jpg');
    await _pumpEditor(tester, settings);

    expect(
      find.byKey(const ValueKey<String>('edit-profile-remove-cover')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('edit-profile-remove-cover')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('edit-profile-save')));
    await tester.pumpAndSettle();
    expect(settings.profileCoverPath, isNull);
  });

  test('Kids Mode filters the catalogue and search without touching the rest',
      () {
    final List<String> defaultAnime = MockCatalogue.forType(ContentType.anime)
        .map((title) => title.id)
        .toList();
    expect(defaultAnime, isNot(contains('static-bloom')));

    final List<String> allAnime = MockCatalogue.forType(
      ContentType.anime,
      adultMode: true,
    ).map((title) => title.id).toList();
    final List<String> kidsAnime = MockCatalogue.forType(
      ContentType.anime,
      kidsMode: true,
      adultMode: true,
    ).map((title) => title.id).toList();
    expect(allAnime, contains('static-bloom'));
    expect(kidsAnime, isNot(contains('static-bloom')));
    expect(kidsAnime, contains('astra-vale'));

    expect(
      MockCatalogue.search('static bloom', adultMode: true)
          .map((CatalogueEntry entry) => entry.title.id),
      contains('static-bloom'),
    );
    expect(
      MockCatalogue.search('static bloom'),
      isEmpty,
    );
    expect(
      MockCatalogue.search(
        'static bloom',
        kidsMode: true,
        adultMode: true,
      ).map((CatalogueEntry entry) => entry.title.id),
      isNot(contains('static-bloom')),
    );
    expect(
      MockCatalogue.forGenre(
        'Horror',
        kidsMode: true,
        adultMode: true,
      ).map((entry) => entry.title.id),
      isNot(contains('thornfield')),
    );
    expect(
      MockCatalogue.genresFor(kidsMode: true, adultMode: true),
      isNotEmpty,
    );
  });

  testWidgets('Kids Mode hides adult titles on Home and in My List',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileKidsMode(true);
    settings.setContentType(ContentType.anime);

    await tester.pumpWidget(
      testApp(
        const HomeScreen(
          repository: MockHomeRepository(delay: Duration.zero),
        ),
        settings,
      ),
    );
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('poster-title-static-bloom')),
      findsNothing,
    );
    // Home rows rotate their visible window every few days; at least one safe
    // poster must still be shown while the adult title stays hidden.
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>)
                .value
                .startsWith('poster-title-'),
      ),
      findsWidgets,
    );

    settings.setContentType(ContentType.movieTv);
    await tester.pumpWidget(
      testApp(const MyListScreen(), settings),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-last-cartographer')),
      findsWidgets,
    );
  });

  testWidgets('a hidden detail deep link shows the Kids Mode state',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    settings.setProfileKidsMode(true);
    final entry = MockCatalogue.entryFor('midnight-transit');
    expect(entry, isNotNull);
    await tester.pumpWidget(
      testApp(TitleDetailScreen(entry: entry!), settings),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not available in Kids Mode'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('detail-kids-blocked')),
        findsOneWidget);
  });

  testWidgets('Kids Mode hides adult credits and Recycle Bin rows',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MockLibrary.ensureSeeded(settings);
    settings.setProfileKidsMode(true);
    settings.removeFromLibrary('midnight-transit');

    final MockPerson? person = MockLibrary.personFor('kenji-arata');
    expect(person, isNotNull);
    await tester.pumpWidget(testApp(PersonScreen(person: person!), settings));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('poster-title-quiet-engine')),
      findsWidgets,
    );

    await tester.pumpWidget(testApp(const RecycleBinScreen(), settings));
    await tester.pumpAndSettle();
    expect(find.text('Hidden by Kids Mode'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('poster-title-midnight-transit')),
      findsNothing,
    );
  });

  test('profile pictures use the CR-18 downscale values and clean up safely',
      () async {
    expect(profileAvatarEdge, 512);
    expect(profileCoverEdge, 1440);
    expect(profileJpegQuality, 85);

    final Directory temp =
        await Directory.systemTemp.createTemp('movexa-profile-');
    try {
      final File file = File('${temp.path}${Platform.pathSeparator}avatar.jpg');
      await file.writeAsBytes(<int>[1, 2, 3]);
      expect(file.existsSync(), isTrue);
      await deleteProfileImage(file.path);
      expect(file.existsSync(), isFalse);
      await deleteProfileImage(file.path);
      await deleteProfileImage(null);
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
