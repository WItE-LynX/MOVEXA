import '../../../core/content/content_type.dart';
import '../../../core/library/title_snapshot.dart';
import '../../../core/settings/app_settings.dart';
import '../../home/models/home_models.dart';
import 'mock_catalogue.dart';

export 'mock_catalogue.dart' show CatalogueEntry;

/// Resolves a saved title id against user-saved snapshots first, then the
/// offline local catalogue for explicit fixtures. Provider/source titles are
/// persisted when the viewer saves or plays them, so My List and History never
/// need to auto-seed fictional demo rows.
CatalogueEntry? resolveCatalogueEntry(
  AppSettingsController settings,
  String titleId, {
  ContentType? contentType,
}) {
  final TitleSnapshot? snapshot = settings.titleSnapshot(titleId);
  if (snapshot != null) {
    final MediaTitle? title = MediaTitle.fromJson(snapshot.title);
    if (title != null) {
      return CatalogueEntry(
        contentType: contentType ?? snapshot.contentType,
        title: title,
      );
    }
  }
  final CatalogueEntry? local = MockCatalogue.entryFor(titleId);
  if (local == null) return null;
  if (contentType != null && contentType != local.contentType) {
    return CatalogueEntry(
      contentType: contentType,
      title: local.title,
    );
  }
  return local;
}
