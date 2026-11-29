import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import 'title_detail_screen.dart';

/// S12 - Person.
///
/// Local fixture credits only. Selecting a work opens S29.
class PersonScreen extends StatelessWidget {
  const PersonScreen({super.key, required this.person});

  final MockPerson person;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool kidsMode =
        AppSettingsScope.maybeOf(context)?.profileKidsMode ?? false;
    final List<CatalogueEntry> works = kidsMode
        ? person.related
            .where((CatalogueEntry entry) => !entry.title.adultRated)
            .toList(growable: false)
        : person.related;
    return Scaffold(
      key: const ValueKey<String>('person-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: const Text('Person')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Row(
            children: <Widget>[
              ClipOval(
                child: SizedBox(
                  width: AppSizes.avatarLarge,
                  height: AppSizes.avatarLarge,
                  child: Artwork(
                    artIndex: person.id.length,
                    seed: person.name,
                    glyphSize: 40,
                    glyphOpacity: 0.14,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(person.name, style: AppText.title),
                    const SizedBox(height: 2),
                    Text(person.role, style: AppText.listSubtitle),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(person.bio, style: AppText.body),
          const SizedBox(height: AppSpacing.x6),
          Text('Appears in', style: AppText.title),
          const SizedBox(height: AppSpacing.x3),
          if (works.isEmpty)
            Text(
              'No local works are attached to this fixture.',
              style: AppText.listSubtitle,
            )
          else
            PosterGrid(
              entries: works,
              onOpen: (CatalogueEntry entry) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TitleDetailScreen(entry: entry),
                  ),
                );
              },
            ),
          const SizedBox(height: AppSpacing.x6),
          Text(
            'All credits are fictional local fixtures. No third-party person '
            'or artwork is referenced.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

/// Keeps the person route reachable by canonical id for tests and deep links.
CatalogueEntry? catalogueEntryForPerson(String id) =>
    MockCatalogue.entryFor(id);
