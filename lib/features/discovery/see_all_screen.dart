import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../detail/title_detail_screen.dart';

/// S11 - See all.
///
/// Full 3-column grid for a Home row or a genre selection. The originating
/// title and query stay in the app bar so the context is never lost.
class SeeAllScreen extends StatelessWidget {
  const SeeAllScreen({
    super.key,
    required this.title,
    required this.entries,
  });

  final String title;
  final List<CatalogueEntry> entries;

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Set<String> saved =
        settings.libraryEntries.map((entry) => entry.titleId).toSet();
    // Any source (Home row, genre grid or a future list) passes through the
    // same Kids Mode gate.
    final List<CatalogueEntry> visible = settings.profileKidsMode
        ? entries
            .where((CatalogueEntry entry) => !entry.title.adultRated)
            .toList(growable: false)
        : entries;
    return Scaffold(
      key: const ValueKey<String>('see-all-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: Text(title)),
      body: LocalLoader(
        child: visible.isEmpty
            ? const AppEmptyView(
                icon: Icons.grid_off_rounded,
                title: 'Nothing to show',
                message: 'This local row has no titles. Try another row or '
                    'switch the content type.',
              )
            : GridView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.seeAllSideMargin,
                  AppSpacing.x4,
                  AppSizes.seeAllSideMargin,
                  AppSpacing.x8,
                ),
                itemCount: visible.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: AppSizes.seeAllGap,
                  mainAxisSpacing: AppSizes.gridRowSpacing,
                  childAspectRatio: 0.47,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final CatalogueEntry entry = visible[index];
                  return CataloguePoster(
                    key: ValueKey<String>('see-all-${entry.id}'),
                    entry: entry,
                    saved: saved.contains(entry.id),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TitleDetailScreen(entry: entry),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

/// Builds a See-all grid for a genre inside one content type.
SeeAllScreen seeAllForGenre(String genre, ContentType type) {
  final List<CatalogueEntry> entries =
      MockCatalogue.forGenre(genre, type: type);
  return SeeAllScreen(title: '$genre · ${type.label}', entries: entries);
}
