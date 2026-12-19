import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../catalogue/data/title_resolver.dart';

/// Live Profile-tab counts for the single local profile (CR-17, Q-114).
///
/// My List counts every saved title across all four content types. In progress
/// counts the Watching primary status; the library schema has no separate
/// Reading status yet, so manga/novel titles use the same Watching value.
/// Completed counts the Completed primary status. Titles hidden by Kids Mode
/// are excluded so the badge can never leak a hidden title's existence.
class ProfileStats {
  const ProfileStats({
    required this.saved,
    required this.inProgress,
    required this.completed,
  });

  static const ProfileStats empty = ProfileStats(
    saved: 0,
    inProgress: 0,
    completed: 0,
  );

  final int saved;
  final int inProgress;
  final int completed;

  static ProfileStats of(AppSettingsController settings) {
    int saved = 0;
    int inProgress = 0;
    int completed = 0;
    for (final LibraryEntry entry in settings.libraryEntries) {
      if (!settings.showsAdultContent) {
        final CatalogueEntry? catalogue = resolveCatalogueEntry(
          settings,
          entry.titleId,
          contentType: entry.contentType,
        );
        if (catalogue != null && catalogue.title.adultRated) continue;
      }
      saved += 1;
      if (entry.hasStatus(LibraryStatus.watching)) inProgress += 1;
      if (entry.hasStatus(LibraryStatus.completed)) completed += 1;
    }
    return ProfileStats(
      saved: saved,
      inProgress: inProgress,
      completed: completed,
    );
  }
}
