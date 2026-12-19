import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/provider_tile.dart';
import 'package:movexa/features/catalogue/data/mock_catalogue.dart';
import 'package:movexa/features/catalogue/data/mock_providers.dart';
import 'package:movexa/features/catalogue/data/provider_seed.dart';
import 'package:movexa/features/home/data/mock_home_repository.dart';
import 'package:movexa/features/home/home_screen.dart';
import 'package:movexa/features/settings/streaming_provider_screen.dart';
import 'package:movexa/features/settings/streaming_services_screen.dart';

import 'test_harness.dart';

Map<String, Object?> _manifest() {
  final File file = File('assets/streaming_logos/manifest.json');
  expect(file.existsSync(), isTrue, reason: 'run the optimizer first');
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

AssetImage _assetOf(Image image) {
  final ImageProvider<Object> provider = image.image;
  if (provider is ResizeImage) {
    return provider.imageProvider as AssetImage;
  }
  return provider as AssetImage;
}

void main() {
  group('CR-41 supplied streaming logos', () {
    test('the manifest maps every supplied file and records no stray file', () {
      final Map<String, Object?> manifest = _manifest();
      expect(manifest['providerCount'], 78);
      expect(manifest['primaryFileCount'], 78);
      expect(manifest['mappedProviderCount'], 73);
      expect(manifest['lightVariantCount'], 21);
      expect(manifest['unmatchedFiles'], isEmpty);
      expect(
        manifest['unmatchedProviders'],
        <String>['jiohotstar', 'hulu', 'peacock', 'sonyliv', 'zee5'],
      );

      final List<Object?> entries = manifest['entries']! as List<Object?>;
      expect(entries, hasLength(73));
      final Set<String> mapped = <String>{};
      final Map<String, int> tones = <String, int>{};
      int light = 0;
      for (final Object? raw in entries) {
        final Map<String, Object?> entry = raw! as Map<String, Object?>;
        final String file = entry['file']! as String;
        final String provider = entry['providerId']! as String;
        final String output = entry['output']! as String;
        final String tone = entry['tone']! as String;
        expect(mapped.add(file), isTrue, reason: file);
        expect(providerById(provider), isNotNull, reason: provider);
        expect(entry['width'], 256, reason: provider);
        expect(entry['height'], 256, reason: provider);
        expect((entry['bytes']! as int) > 0, isTrue, reason: provider);
        expect(File(output).existsSync(), isTrue, reason: output);
        tones[tone] = (tones[tone] ?? 0) + 1;
        final Object? lightOutput = entry['lightOutput'];
        if (lightOutput != null) {
          light++;
          expect(File(lightOutput as String).existsSync(), isTrue);
        }
      }
      expect(mapped, hasLength(73));
      expect(light, 21);
      expect(tones, <String, int>{'auto': 34, 'darkTile': 8, 'lightTile': 31});

      final Map<String, Object?> aliases =
          manifest['aliases']! as Map<String, Object?>;
      expect(aliases, hasLength(5));
      expect(aliases['prime.png'], 'prime');
      expect(aliases['apple.png'], 'apple');
      expect(aliases['disney.png'], 'disney');
      expect(aliases['hbo.png'], 'hbo');
      expect(aliases['paramount.png'], 'paramount');
    });

    test('provider list follows the files and keeps the neutral five', () {
      expect(kStreamingProviders, hasLength(78));
      expect(
        kStreamingProviders.map((StreamingProvider p) => p.id).toSet(),
        hasLength(78),
      );
      expect(
        kStreamingProviders.where((StreamingProvider p) => p.hasLogo).length,
        73,
      );
      expect(
        kStreamingProviders
            .where((StreamingProvider p) => !p.hasLogo)
            .map((StreamingProvider p) => p.id)
            .toSet(),
        <String>{'jiohotstar', 'hulu', 'peacock', 'sonyliv', 'zee5'},
      );
      expect(providerById('prime')!.name, 'Prime Video');
      expect(providerById('prime')!.logoAsset, contains('prime.png'));
      expect(providerById('apple')!.name, 'Apple TV+');
      expect(providerById('disney')!.name, 'Disney+');
      expect(providerById('hbo')!.name, 'HBO Max');
      expect(providerById('paramount')!.name, 'Paramount+');
      expect(
          providerById('paramount-plus-premium')!.name, 'Paramount+ Premium');
      expect(providerById('kocowa')!.name, 'Kocowa');
      expect(providerById('mubi')!.name, 'MUBI');
    });

    test('types are sensible and never offer Manga or Novels', () {
      expect(providersForType(ContentType.manga), isEmpty);
      expect(providersForType(ContentType.novel), isEmpty);
      expect(providersForType(ContentType.anime), hasLength(15));
      expect(providersForType(ContentType.movieTv), hasLength(77));
      expect(providerById('crunchyroll')!.animeOnly, isTrue);
      expect(
          providerById('crunchyroll')!.carries(ContentType.movieTv), isFalse);
      expect(providerById('hbo')!.carries(ContentType.anime), isFalse);
      expect(providerById('hbo')!.carries(ContentType.movieTv), isTrue);
      for (final StreamingProvider provider in kStreamingProviders) {
        expect(provider.types, isNotEmpty, reason: provider.id);
        expect(
          provider.types.every((ContentType type) =>
              type == ContentType.anime || type == ContentType.movieTv),
          isTrue,
          reason: provider.id,
        );
      }
    });

    test('every provider page has a local title for every type it carries', () {
      final Set<String> known =
          kStreamingProviders.map((StreamingProvider p) => p.id).toSet();
      for (final CatalogueEntry entry in MockCatalogue.all) {
        for (final String providerId in entry.title.providerIds) {
          expect(
            known,
            contains(providerId),
            reason: '${entry.id} references $providerId',
          );
        }
      }

      for (final StreamingProvider provider in kStreamingProviders) {
        // Coverage is measured against the full local catalogue. Adult-flagged
        // titles are hidden by default, so a provider whose only title for a
        // carried type is adult can be empty until Adult Mode is enabled.
        final List<CatalogueEntry> titles =
            titlesForProvider(provider, adultMode: true);
        expect(titles, isNotEmpty, reason: provider.id);
        expect(
          titles.every(
            (CatalogueEntry entry) => provider.carries(entry.contentType),
          ),
          isTrue,
          reason: provider.id,
        );
        expect(
          titlesForProvider(provider).any(
            (CatalogueEntry entry) => entry.title.adultRated,
          ),
          isFalse,
          reason: '${provider.id} leaks an adult title by default',
        );
        for (final ContentType type in provider.types) {
          expect(
            titles.any((CatalogueEntry entry) => entry.contentType == type),
            isTrue,
            reason: '${provider.id} has no ${type.name} title',
          );
        }
      }
    });

    test('the Home row is a logo-backed featured subset', () {
      expect(kFeaturedStreamingProviders, hasLength(12));
      for (final StreamingProvider provider in kFeaturedStreamingProviders) {
        expect(provider.hasLogo, isTrue, reason: provider.id);
        expect(titlesForProvider(provider), isNotEmpty, reason: provider.id);
      }
      expect(
        kFeaturedStreamingProviders.map((StreamingProvider p) => p.id).toList(),
        kFeaturedProviderIds,
      );
      expect(
        kFeaturedStreamingProviders
            .any((StreamingProvider p) => p.id == 'hulu'),
        isFalse,
      );
    });

    test('logo variants and tile backings stay readable', () {
      final StreamingProvider channel4 = providerById('channel-4')!;
      expect(channel4.logoTone, ProviderLogoTone.darkTile);
      expect(channel4.darkTileFor(lightTheme: true), isTrue);
      expect(channel4.darkTileFor(lightTheme: false), isTrue);

      final StreamingProvider apple = providerById('apple')!;
      expect(apple.logoTone, ProviderLogoTone.lightTile);
      expect(apple.darkTileFor(lightTheme: true), isFalse);
      expect(apple.darkTileFor(lightTheme: false), isFalse);

      final StreamingProvider netflix = providerById('netflix')!;
      expect(netflix.logoTone, ProviderLogoTone.auto);
      expect(netflix.darkTileFor(lightTheme: true), isFalse);
      expect(netflix.darkTileFor(lightTheme: false), isTrue);

      final StreamingProvider crunchyroll = providerById('crunchyroll')!;
      expect(crunchyroll.logoTone, ProviderLogoTone.lightTile);
      expect(crunchyroll.darkTileFor(lightTheme: true), isFalse);
      expect(crunchyroll.darkTileFor(lightTheme: false), isFalse);

      final StreamingProvider sunNxt = providerById('sun-nxt')!;
      expect(sunNxt.logoTone, ProviderLogoTone.lightTile);
      expect(sunNxt.logoLightAsset, isNotNull);
      expect(sunNxt.darkTileFor(lightTheme: false), isFalse);

      final StreamingProvider artiflix = providerById('artiflix')!;
      expect(artiflix.logoLightAsset, isNotNull);
      expect(artiflix.logoFor(lightTheme: true), endsWith('_light.png'));
      expect(
          artiflix.logoFor(lightTheme: false), isNot(endsWith('_light.png')));
    });

    testWidgets('ProviderTile renders the supplied mark on its safe backing',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: Center(
              child: ProviderTile(provider: providerById('netflix')!),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      final Finder imageFinder = find.descendant(
        of: find.byType(ProviderTile),
        matching: find.byType(Image),
      );
      expect(imageFinder, findsOneWidget);
      expect(
        _assetOf(tester.widget<Image>(imageFinder)).assetName,
        'assets/streaming_logos/netflix.png',
      );

      final StreamingProvider hulu = providerById('hulu')!;
      await tester.pumpWidget(
        testApp(
          Scaffold(body: Center(child: ProviderTile(provider: hulu))),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ProviderTile),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(find.text('H'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('light theme selects the supplied light alternate',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings(
        <String, Object>{'theme_prefs.mode': 'light'},
      );
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: Center(
              child: ProviderTile(provider: providerById('artiflix')!),
            ),
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      final Finder imageFinder = find.descendant(
        of: find.byType(ProviderTile),
        matching: find.byType(Image),
      );
      expect(imageFinder, findsOneWidget);
      expect(
        _assetOf(tester.widget<Image>(imageFinder)).assetName,
        'assets/streaming_logos/artiflix_light.png',
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Home shows the featured logos and See All lists all brands',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const HomeScreen(
              repository: MockHomeRepository(delay: Duration.zero)),
          settings,
        ),
      );
      await pumpSettled(tester);

      expect(
        find.byKey(const ValueKey<String>('provider-netflix')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('provider-hulu')),
        findsNothing,
      );

      await tester.pumpWidget(
        testApp(const StreamingServicesScreen(), settings),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Browsing only. Titles still play through your own source',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('streaming-provider-crunchyroll')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('streaming-provider-zee5')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('streaming-provider-acorn-tv')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('provider header shows the logo and only its own type chips',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          StreamingProviderScreen(
            provider: providerById('crunchyroll')!,
            loadingDelay: Duration.zero,
          ),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('provider-type-anime')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('provider-type-movieTv')),
        findsNothing,
      );
      final Finder imageFinder = find.descendant(
        of: find.byType(ProviderTile),
        matching: find.byType(Image),
      );
      expect(imageFinder, findsOneWidget);
      expect(
        _assetOf(tester.widget<Image>(imageFinder)).assetName,
        'assets/streaming_logos/crunchyroll.png',
      );
      expect(find.text('New releases'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('provider-sample-badge')),
        findsOneWidget,
      );
      expect(find.text('SAMPLE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
