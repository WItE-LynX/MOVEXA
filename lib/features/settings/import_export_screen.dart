import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/backup/local_transfer.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import 'backup_screen.dart';

/// S84 - Library import and export.
///
/// Uses the validated local backup envelope as a clipboard-friendly JSON
/// document. No file picker, cloud, MAL or AniList transfer exists. Import
/// previews the merge and keeps existing local rows unless the user explicitly
/// opts into replacement.
class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  final TextEditingController _exportController = TextEditingController();
  final TextEditingController _importController = TextEditingController();

  bool _validating = false;
  bool _replaceConflicts = false;
  LocalTransferPreview? _preview;
  String? _error;

  @override
  void dispose() {
    _exportController.dispose();
    _importController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final bool hasExport = _exportController.text.isNotEmpty;

    return AppPageScaffold(
      key: const ValueKey<String>('import-export-screen'),
      title: 'Import / export',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'Local library transfer only. The JSON envelope contains '
                'your library, custom lists and history. No MAL, AniList, '
                'cloud or file-picker request is made.',
          ),
          const SettingsSectionLabel('Export', icon: Icons.upload_file_rounded),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('import-export-create'),
                icon: Icons.save_alt_rounded,
                title: 'Create local export',
                subtitle: '${settings.libraryEntries.length} titles · '
                    '${settings.customLists.length} lists · '
                    '${settings.history.length} history rows',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _createExport(settings),
              ),
              SettingsTile(
                key: const ValueKey<String>('import-export-backup'),
                icon: Icons.backup_outlined,
                title: 'Open Backup & Restore',
                subtitle: 'The same envelope can be restored locally',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: 'S54'),
                    builder: (_) => const BackupScreen(),
                  ),
                ),
              ),
            ],
          ),
          if (hasExport) ...<Widget>[
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.x3),
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: palette.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Export ready', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x2),
                  TextField(
                    key: const ValueKey<String>('import-export-envelope'),
                    controller: _exportController,
                    readOnly: true,
                    maxLines: 6,
                    style: AppText.caption,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Wrap(
                    spacing: AppSpacing.x2,
                    runSpacing: AppSpacing.x1,
                    children: <Widget>[
                      TextButton.icon(
                        key: const ValueKey<String>('import-export-copy'),
                        onPressed: () => _copyExport(),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy JSON'),
                      ),
                      TextButton.icon(
                        key: const ValueKey<String>('import-export-use'),
                        onPressed: () => _useForImport(),
                        icon: const Icon(Icons.input_rounded, size: 18),
                        label: const Text('Use for import'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SettingsSectionLabel('Import', icon: Icons.download_rounded),
          TextField(
            key: const ValueKey<String>('import-export-input'),
            controller: _importController,
            minLines: 4,
            maxLines: 8,
            style: AppText.caption,
            onChanged: (_) {
              if (_preview == null && _error == null) return;
              setState(() {
                _preview = null;
                _error = null;
              });
            },
            decoration: const InputDecoration(
              hintText: 'Paste a MOVEXA export here',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: <Widget>[
              FilledButton.icon(
                key: const ValueKey<String>('import-export-validate'),
                onPressed: _validating ? null : () => _validate(settings),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Validate'),
              ),
              if (_validating) ...<Widget>[
                const SizedBox(width: AppSpacing.x3),
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.x3),
            Container(
              key: const ValueKey<String>('import-export-error'),
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: palette.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: palette.danger.withValues(alpha: 0.38),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.error_outline_rounded, color: palette.danger),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Text(
                      _error!,
                      style: AppText.caption.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_preview != null) _previewCard(_preview!),
          if (!hasExport && _preview == null && _error == null) ...<Widget>[
            const SizedBox(height: AppSpacing.x4),
            Text(
              'Nothing to preview yet. Create an export or paste one above.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _previewCard(LocalTransferPreview preview) {
    final AppPalette palette = AppPalette.of(context);
    if (!preview.valid) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SettingsSectionLabel('Preview', icon: Icons.preview_outlined),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.schema_outlined,
                title: 'Schema',
                subtitle: _createdLabel(preview.createdAt),
                trailing: StatusPill(
                  label: 'v${preview.schema}',
                  configured: true,
                ),
              ),
              SettingsTile(
                icon: Icons.video_library_outlined,
                title: 'Library',
                subtitle: preview.isEmpty
                    ? 'No library rows in this export'
                    : '${preview.newTitles} new · '
                        '${preview.existingTitles} existing · '
                        '${preview.localOnlyTitles} stay local',
                trailing: Text(
                  '${preview.libraryCount}',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
              SettingsTile(
                icon: Icons.playlist_add_rounded,
                title: 'Custom lists',
                subtitle: '${preview.newLists} new · existing lists stay',
                trailing: Text(
                  '${preview.listCount}',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
              SettingsTile(
                icon: Icons.history_rounded,
                title: 'History',
                subtitle: '${preview.newHistory} newer row(s) would apply',
                trailing: Text(
                  '${preview.historyCount}',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ),
            ],
          ),
          if (preview.isEmpty)
            const InfoBanner(
              message: 'This export has no library, custom-list or history '
                  'rows, so it cannot be applied.',
            ),
          if (preview.conflictingTitles > 0)
            InfoBanner(
              message: '${preview.conflictingTitles} existing title(s) differ '
                  'from the export. By default the local copy wins; enable '
                  'replacement below only if you want the imported copy.',
            ),
          if (!preview.isEmpty) ...<Widget>[
            CheckboxListTile(
              key: const ValueKey<String>('import-export-replace'),
              value: _replaceConflicts,
              onChanged: (bool? value) =>
                  setState(() => _replaceConflicts = value ?? false),
              title:
                  const Text('Replace existing titles with the imported copy'),
              subtitle: const Text(
                'Off keeps every local title, list row and status. On lets the '
                'export replace matching rows.',
              ),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                key: const ValueKey<String>('import-export-apply'),
                onPressed: () => _apply(AppSettingsScope.of(context), preview),
                icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
                label: const Text('Import library'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _createExport(AppSettingsController settings) {
    final String envelope = settings.createLocalBackup();
    setState(() {
      _exportController.text = envelope;
      _preview = null;
      _error = null;
    });
    _snack('Local export created on this device.');
  }

  Future<void> _copyExport() async {
    if (_exportController.text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _exportController.text));
    if (!mounted) return;
    _snack('Export copied to the clipboard.');
  }

  void _useForImport() {
    if (_exportController.text.isEmpty) return;
    _importController.text = _exportController.text;
    final AppSettingsController settings = AppSettingsScope.of(context);
    _validate(settings);
  }

  Future<void> _validate(AppSettingsController settings) async {
    final String raw = _importController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _preview = null;
        _error = 'Paste a MOVEXA export to preview it.';
      });
      return;
    }
    setState(() {
      _validating = true;
      _preview = null;
      _error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    final LocalTransferPreview preview = settings.previewLocalImport(raw);
    setState(() {
      _validating = false;
      if (preview.valid) {
        _preview = preview;
        _error = null;
      } else {
        _preview = null;
        _error = preview.error ?? 'This export could not be read.';
      }
    });
  }

  Future<void> _apply(
    AppSettingsController settings,
    LocalTransferPreview preview,
  ) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Import this library?',
      message: '${preview.newTitles} new title(s) will be added and '
          '${preview.existingTitles} existing title(s) will be kept unless '
          'replacement is enabled. Your appearance, preferences and profile '
          'are unchanged.',
      confirmLabel: 'Import',
    );
    if (!confirmed) return;
    final String raw = _importController.text.trim();
    final bool applied = settings.importLocalEnvelope(
      raw,
      replaceConflicts: _replaceConflicts,
    );
    if (!mounted) return;
    _snack(
      applied
          ? 'Library import applied. ${preview.newTitles} new title(s) added.'
          : 'The export could not be applied.',
    );
  }

  void _snack(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  String _createdLabel(DateTime? value) {
    if (value == null) return 'Creation time not recorded';
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String hour = value.hour.toString().padLeft(2, '0');
    final String minute = value.minute.toString().padLeft(2, '0');
    return 'Created $day/$month/${value.year} $hour:$minute';
  }
}
