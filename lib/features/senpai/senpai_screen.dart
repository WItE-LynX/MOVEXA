import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../companions/data/companion_catalogue.dart';
import '../companions/data/companion_import.dart';
import '../companions/data/companion_library.dart';
import '../companions/data/companion_models.dart';

/// Opens the system file picker for one companion ZIP and returns its bytes.
typedef CompanionZipPicker = Future<Uint8List?> Function();

/// Opens the system file picker for loose companion files (a JSON manifest
/// and/or PNG frames, or even a ZIP) and returns their bytes by file name.
typedef CompanionFilesPicker = Future<Map<String, Uint8List>?> Function();

/// Default picker used by the gallery: one `.zip` via the system file picker.
Future<Uint8List?> pickCompanionZip() async {
  final PlatformFile? file = await FilePicker.pickFile(
    dialogTitle: 'Choose companion ZIP',
    type: FileType.custom,
    allowedExtensions: <String>['zip'],
  );
  if (file == null) return null;
  return file.readAsBytes();
}

/// Default no-ZIP picker: JSON metadata, Shimeji XML, and/or PNG frames (or a
/// ZIP) chosen directly from a folder without archiving them first.
Future<Map<String, Uint8List>?> pickCompanionFiles() async {
  final List<PlatformFile> files = await FilePicker.pickFiles(
    dialogTitle: 'Choose companion JSON, XML or PNG files',
    type: FileType.custom,
    allowedExtensions: <String>['json', 'xml', 'png', 'zip'],
  );
  if (files.isEmpty) return null;
  final Map<String, Uint8List> result = <String, Uint8List>{};
  for (final PlatformFile file in files) {
    result[file.name] = await file.readAsBytes();
  }
  return result;
}

/// S88 — Senpai companion gallery (CR-42, CR-71).
///
/// The shelf follows the supplied companion library: Sassy, Xeia and LynX are
/// included, Sassy is the default and opens the shelf first, and user ZIP
/// packages can be added from here. All art stays on the device.
class SenpaiScreen extends StatefulWidget {
  const SenpaiScreen({
    super.key,
    this.pickZip = pickCompanionZip,
    this.pickFiles = pickCompanionFiles,
  });

  /// Test hook; production uses the system file picker.
  final CompanionZipPicker pickZip;

  /// Test hook for no-ZIP import; production uses the system file picker.
  final CompanionFilesPicker pickFiles;

  @override
  State<SenpaiScreen> createState() => _SenpaiScreenState();
}

class _SenpaiScreenState extends State<SenpaiScreen> {
  bool _importing = false;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickAndImport(
    AppSettingsController settings, {
    required bool fromZip,
  }) async {
    if (_importing) return;
    setState(() => _importing = true);
    try {
      final CompanionSeed? seed;
      if (fromZip) {
        final Uint8List? bytes = await widget.pickZip();
        if (bytes == null || !mounted) return;
        seed = await CompanionCatalogue.instance.importZip(bytes);
      } else {
        final Map<String, Uint8List>? files = await widget.pickFiles();
        if (files == null || files.isEmpty || !mounted) return;
        seed = await CompanionCatalogue.instance.importFiles(files);
      }
      if (!mounted) return;
      CompanionLibrary(settings: settings).select(seed);
      _showMessage(context, '${seed.name} imported and summoned.');
    } on CompanionImportException catch (error) {
      if (mounted) _showMessage(context, 'Import failed: ${error.message}');
    } catch (error) {
      if (mounted) _showMessage(context, 'Import failed: $error');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _summon(CompanionLibrary library, CompanionSeed seed) {
    library.select(seed);
    _showMessage(context, '${seed.name} summoned.');
  }

  void _dismiss(CompanionLibrary library, CompanionSeed seed) {
    library.dismiss();
    _showMessage(context, '${seed.name} dismissed.');
  }

  Future<void> _deleteCompanion(
    AppSettingsController settings,
    CompanionSeed seed,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Delete ${seed.name}?'),
          content: const Text(
            'This removes the imported companion from this device. '
            'This cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey<String>('companion-delete-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    final bool wasActive = library.activeCompanion.id == seed.id;
    try {
      final bool removed = await CompanionCatalogue.instance.remove(seed.id);
      if (!mounted) return;
      if (!removed) {
        _showMessage(context, '${seed.name} is no longer installed.');
        return;
      }
      if (wasActive) {
        settings.setPrefString(
          CompanionLibrary.activeKey,
          library.defaultCompanion.id,
        );
      }
      _showMessage(context, '${seed.name} deleted.');
    } on CompanionImportException catch (error) {
      if (mounted) _showMessage(context, 'Delete failed: ${error.message}');
    } catch (error) {
      if (mounted) _showMessage(context, 'Delete failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final CompanionLibrary library = CompanionLibrary(settings: settings);

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        settings,
        CompanionCatalogue.instance,
      ]),
      builder: (BuildContext context, Widget? _) {
        return AppPageScaffold(
          key: const ValueKey<String>('senpai-screen'),
          title: 'Senpai',
          body: CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                  AppSpacing.pageInset,
                  AppSpacing.x4,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _ActiveCard(
                        library: library,
                        onSummon: () =>
                            _summon(library, library.activeCompanion),
                        onDismiss: () =>
                            _dismiss(library, library.activeCompanion),
                      ),
                      const SizedBox(height: AppSpacing.x5),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${library.companions.length} companions',
                              style: AppText.headline,
                            ),
                          ),
                          Text(
                            'All included',
                            style: AppText.caption.copyWith(
                              color: palette.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        'Sassy, Xeia and LynX are included. Sassy is the '
                        'default. Add a MOVEXA or Shimeji ZIP, or JSON, XML '
                        'and PNG files. Imported packs can be deleted. All '
                        'art stays on the device.',
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Wrap(
                        spacing: AppSpacing.x2,
                        runSpacing: AppSpacing.x2,
                        children: <Widget>[
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'companion-add-button',
                            ),
                            onPressed: _importing
                                ? null
                                : () => unawaited(
                                      _pickAndImport(settings, fromZip: true),
                                    ),
                            icon: _importing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.add_rounded),
                            label: Text(
                              _importing ? 'Importing...' : 'Add companion',
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'companion-add-files-button',
                            ),
                            onPressed: _importing
                                ? null
                                : () => unawaited(
                                      _pickAndImport(settings, fromZip: false),
                                    ),
                            icon: const Icon(Icons.folder_open_rounded),
                            label: const Text('Add files (no ZIP)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  0,
                  AppSpacing.pageInset,
                  AppSpacing.x8,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSizes.gridSpacing,
                    mainAxisSpacing: AppSizes.gridSpacing,
                    childAspectRatio: 0.70,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      final CompanionSeed seed = library.companions[index];
                      return _CompanionCard(
                        key: ValueKey<String>('companion-card-${seed.id}'),
                        seed: seed,
                        library: library,
                        onSummon: () => _summon(library, seed),
                        onDismiss: () => _dismiss(library, seed),
                        onDelete: seed.isImported
                            ? () => unawaited(
                                  _deleteCompanion(settings, seed),
                                )
                            : null,
                      );
                    },
                    childCount: library.companions.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({
    required this.library,
    required this.onSummon,
    required this.onDismiss,
  });

  final CompanionLibrary library;
  final VoidCallback onSummon;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final CompanionSeed active = library.activeCompanion;
    final bool visible = library.visible;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            active.accentColor.withValues(alpha: 0.20),
            palette.surface,
          ],
        ),
      ),
      child: Row(
        children: <Widget>[
          _Preview(seed: active, size: 74, dimmed: !visible),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(active.name, style: AppText.rowTitle),
                if (active.source.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    active.source,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.x2),
                Text(
                  visible ? 'Roaming now' : 'Dismissed',
                  style: AppText.caption.copyWith(
                    color: visible ? palette.accent : palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          FilledButton.tonal(
            key: const ValueKey<String>('companion-active-toggle'),
            onPressed: visible ? onDismiss : onSummon,
            child: Text(visible ? 'Dismiss' : 'Summon'),
          ),
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({
    super.key,
    required this.seed,
    required this.library,
    required this.onSummon,
    required this.onDismiss,
    this.onDelete,
  });

  final CompanionSeed seed;
  final CompanionLibrary library;
  final VoidCallback onSummon;
  final VoidCallback onDismiss;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool active =
        library.activeCompanion.id == seed.id && library.visible;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: active ? palette.accent : palette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(
                  color: Color.alphaBlend(
                    seed.accentColor.withValues(alpha: 0.12),
                    palette.surface2,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.x3),
                  child: _Preview(
                    seed: seed,
                    size: 96,
                    dimmed: false,
                  ),
                ),
                Positioned(
                  top: AppSpacing.x2,
                  left: AppSpacing.x2,
                  child: _StatePill(
                    label: seed.isDefault
                        ? 'Default'
                        : seed.isImported
                            ? 'Imported'
                            : 'Included',
                    accent: seed.isDefault,
                  ),
                ),
                if (onDelete != null)
                  Positioned(
                    top: AppSpacing.x1,
                    right: AppSpacing.x1,
                    child: IconButton(
                      key: ValueKey<String>('companion-delete-${seed.id}'),
                      tooltip: 'Delete ${seed.name}',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(36, 36),
                        maximumSize: const Size(36, 36),
                        padding: EdgeInsets.zero,
                        backgroundColor:
                            palette.surface.withValues(alpha: 0.86),
                        foregroundColor: palette.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x3,
              AppSpacing.x2,
              AppSpacing.x3,
              AppSpacing.x3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  seed.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowTitle,
                ),
                if (seed.source.trim().isNotEmpty)
                  Text(
                    seed.source,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppText.caption.copyWith(color: palette.textTertiary),
                  ),
                const SizedBox(height: AppSpacing.x2),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    key: ValueKey<String>('companion-action-${seed.id}'),
                    onPressed: active ? onDismiss : onSummon,
                    child: Text(active ? 'Dismiss' : 'Summon'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.seed,
    required this.size,
    required this.dimmed,
  });

  final CompanionSeed seed;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Opacity(
        opacity: dimmed ? 0.42 : 1,
        child: Image(
          image: seed.previewImage(
            decodePx: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          ),
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) {
            return Icon(
              Icons.auto_awesome_rounded,
              size: size * 0.55,
              color: seed.accentColor,
            );
          },
        ),
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.label, required this.accent});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: accent
            ? palette.accent.withValues(alpha: 0.16)
            : palette.surface2.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: accent ? palette.accent : palette.textSecondary,
        ),
      ),
    );
  }
}
