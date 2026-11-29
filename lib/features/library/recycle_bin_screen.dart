import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';

/// S83 - Recycle Bin.
///
/// Recovery surface for reversible library deletions only. Permanent deletion
/// asks for confirmation and cannot be undone.
class RecycleBinScreen extends StatelessWidget {
  const RecycleBinScreen({super.key});

  Future<void> _deleteForever(
    BuildContext context,
    AppSettingsController settings,
    DeletedLibraryEntry item,
  ) async {
    final CatalogueEntry? entry = MockCatalogue.entryFor(item.entry.titleId);
    final bool confirmed = await showAppDialog(
      context,
      title: 'Delete permanently?',
      message: '${entry?.title.title ?? 'This item'} is removed from the '
          'Recycle Bin. This cannot be undone.',
      confirmLabel: 'Delete forever',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    settings.permanentlyDelete(item.entry.titleId);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<DeletedLibraryEntry> allDeleted = settings.recycleBin;
    final List<DeletedLibraryEntry> deleted = settings.profileKidsMode
        ? allDeleted.where((DeletedLibraryEntry item) {
            final CatalogueEntry? entry =
                MockCatalogue.entryFor(item.entry.titleId);
            return entry == null || !entry.title.adultRated;
          }).toList(growable: false)
        : allDeleted;
    final bool hiddenByKids = deleted.length != allDeleted.length;
    return Scaffold(
      key: const ValueKey<String>('recycle-bin-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('Recycle Bin'),
        actions: <Widget>[
          if (deleted.isNotEmpty)
            TextButton(
              key: const ValueKey<String>('recycle-empty'),
              onPressed: () async {
                final bool confirmed = await showAppDialog(
                  context,
                  title: 'Empty Recycle Bin?',
                  message: 'Every deleted library item is removed permanently.',
                  confirmLabel: 'Empty',
                  destructive: true,
                );
                if (confirmed) settings.emptyRecycleBin();
              },
              child: const Text('Empty'),
            ),
        ],
      ),
      body: deleted.isEmpty
          ? AppEmptyView(
              icon: Icons.delete_outline_rounded,
              title:
                  hiddenByKids ? 'Hidden by Kids Mode' : 'Recycle Bin is empty',
              message: hiddenByKids
                  ? 'Turn off Kids Mode in Edit profile to see every deleted '
                      'library item.'
                  : 'Library items removed from My List appear here and can '
                      'be restored. Download files are managed separately.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x2,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                InfoBanner(
                  message: 'Only reversible library deletions appear here. '
                      'Restoring an item returns it to My List with its old '
                      'status.',
                ),
                for (final DeletedLibraryEntry item in deleted)
                  _DeletedRow(
                    key: ValueKey<String>('recycle-${item.entry.titleId}'),
                    item: item,
                    onRestore: () =>
                        settings.restoreFromRecycleBin(item.entry.titleId),
                    onDelete: () => _deleteForever(context, settings, item),
                  ),
                const SizedBox(height: AppSpacing.x4),
                Text(
                  'No retention period is approved. Items stay until you '
                  'restore or delete them.',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
    );
  }
}

class _DeletedRow extends StatelessWidget {
  const _DeletedRow({
    super.key,
    required this.item,
    required this.onRestore,
    required this.onDelete,
  });

  final DeletedLibraryEntry item;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final CatalogueEntry? entry = MockCatalogue.entryFor(item.entry.titleId);
    if (entry == null) return const SizedBox.shrink();
    return LibraryRow(
      entry: entry,
      subtitle: 'Deleted ${_age(item.deletedAt)} · '
          '${item.entry.contentType.label} · '
          '${item.entry.status?.label ?? 'Custom list'}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Restore',
            onPressed: onRestore,
            icon: Icon(Icons.restore_rounded, color: palette.accent),
          ),
          IconButton(
            tooltip: 'Delete permanently',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_forever_outlined,
              color: palette.danger,
            ),
          ),
        ],
      ),
    );
  }

  String _age(DateTime value) {
    final Duration age = DateTime.now().difference(value);
    if (age.inMinutes < 60) return '${age.inMinutes.clamp(1, 59)}m ago';
    if (age.inHours < 24) return '${age.inHours}h ago';
    return '${age.inDays}d ago';
  }
}
