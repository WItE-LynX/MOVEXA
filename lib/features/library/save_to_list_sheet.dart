import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'list_dialogs.dart';

/// S89 — save a title into one or more default or custom lists.
///
/// The sheet is local-only. It writes schema-2 memberships through
/// [AppSettingsController.setMemberships], shows a check animation and closes
/// after the confirmation beat.
Future<bool> showSaveToListSheet(
  BuildContext context,
  CatalogueEntry entry,
) async {
  final bool? saved = await showAppSheet<bool>(
    context,
    title: 'Save to list',
    child: _SaveToListBody(entry: entry),
  );
  return saved ?? false;
}

class _SaveToListBody extends StatefulWidget {
  const _SaveToListBody({required this.entry});

  final CatalogueEntry entry;

  @override
  State<_SaveToListBody> createState() => _SaveToListBodyState();
}

class _SaveToListBodyState extends State<_SaveToListBody> {
  final Set<LibraryStatus> _statuses = <LibraryStatus>{};
  final Set<String> _customIds = <String>{};
  bool _initialised = false;
  bool _busy = false;
  bool _saved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final AppSettingsController settings = AppSettingsScope.of(context);
    _statuses.addAll(settings.statusesFor(widget.entry.id));
    _customIds.addAll(settings.customListIdsFor(widget.entry.id));
  }

  void _toggleStatus(LibraryStatus status) {
    if (_busy) return;
    setState(() {
      if (!_statuses.remove(status)) _statuses.add(status);
    });
  }

  void _toggleCustom(String id) {
    if (_busy) return;
    setState(() {
      if (!_customIds.remove(id)) _customIds.add(id);
    });
  }

  Future<void> _createList() async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final ContentType type = widget.entry.contentType;
    final String? name = await showListNameDialog(
      context,
      title: 'New list',
      confirmLabel: 'Create',
      validate: (String value) {
        if (value.trim().isEmpty) return 'Enter a list name.';
        if (settings.hasCustomListName(value, type)) {
          return 'That name is already used for ${type.shortLabel}.';
        }
        return null;
      },
    );
    if (name == null || !mounted) return;
    final CustomList? list = settings.createCustomList(name, type);
    if (list == null) return;
    setState(() => _customIds.add(list.id));
  }

  Future<void> _save() async {
    if (_busy) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final int count = _statuses.length + _customIds.length;
    if (count == 0 && !settings.isSaved(widget.entry.id)) return;
    setState(() {
      _busy = true;
      _saved = true;
    });
    if (count > 0) {
      settings.rememberTitle(
        widget.entry.id,
        widget.entry.contentType,
        widget.entry.title.toJson(),
      );
    }
    settings.setMemberships(
      widget.entry.id,
      widget.entry.contentType,
      _statuses,
      _customIds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<CustomList> customLists =
        settings.customListsFor(widget.entry.contentType);
    final int count = _statuses.length + _customIds.length;
    final bool removing = count == 0 && settings.isSaved(widget.entry.id);
    final String buttonLabel = _saved
        ? (removing ? 'Removed' : 'Saved')
        : (removing ? 'Remove from My List' : 'Save ($count)');

    return Column(
      key: const ValueKey<String>('save-to-list-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.entry.title.title, style: AppText.title),
        const SizedBox(height: AppSpacing.x1),
        Text(
          '${widget.entry.contentType.label} · choose one or more lists',
          style: AppText.caption.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: AppSpacing.x5),
        const _SectionLabel('DEFAULT LISTS'),
        for (final LibraryStatus status in LibraryStatus.values)
          _CheckRow(
            key: ValueKey<String>('save-list-${status.name}'),
            label: status.label,
            icon: Icons.bookmark_outline_rounded,
            checked: _statuses.contains(status),
            onTap: () => _toggleStatus(status),
          ),
        const SizedBox(height: AppSpacing.x4),
        const _SectionLabel('CUSTOM LISTS'),
        if (customLists.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
            child: Text(
              'No custom lists for ${widget.entry.contentType.shortLabel} yet.',
              style: AppText.caption.copyWith(color: palette.textSecondary),
            ),
          )
        else
          for (final CustomList list in customLists)
            _CheckRow(
              key: ValueKey<String>('save-custom-${list.id}'),
              label: list.name,
              icon: Icons.list_alt_rounded,
              checked: _customIds.contains(list.id),
              onTap: () => _toggleCustom(list.id),
            ),
        TextButton.icon(
          key: const ValueKey<String>('save-new-list'),
          onPressed: _busy ? null : _createList,
          icon: const Icon(Icons.add_rounded, size: AppSizes.iconSmall),
          label: const Text('New list'),
        ),
        const SizedBox(height: AppSpacing.x4),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const ValueKey<String>('save-list-confirm'),
            onPressed: _busy || (count == 0 && !removing) ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: removing ? palette.danger : palette.accent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(AppSizes.minTapTarget),
            ),
            child: AnimatedSwitcher(
              duration: AppDurations.fast,
              child: _saved
                  ? Row(
                      key: const ValueKey<String>('save-check'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          removing
                              ? Icons.delete_outline_rounded
                              : Icons.check_circle_rounded,
                          size: AppSizes.iconMedium,
                        ),
                        const SizedBox(width: AppSpacing.x2),
                        Text(buttonLabel),
                      ],
                    )
                  : Text(
                      buttonLabel,
                      key: const ValueKey<String>('save-label'),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          'Saving is local to this device. No tracker or cloud write is made.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x2),
      child: Text(
        label,
        style: AppText.overline.copyWith(
          color: AppPalette.of(context).textTertiary,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.label,
    required this.icon,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.small),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: <Widget>[
              Checkbox(
                value: checked,
                onChanged: (_) => onTap(),
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: palette.textTertiary),
              ),
              const SizedBox(width: AppSpacing.x1),
              Icon(icon,
                  size: AppSizes.iconSmall, color: palette.textSecondary),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
