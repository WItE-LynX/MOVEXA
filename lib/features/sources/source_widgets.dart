import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/disclaimer.dart';
import 'source_library.dart';
import 'source_models.dart';

/// Small letter/icon tile used by source rows and ecosystem cards.
class SourceAvatar extends StatelessWidget {
  const SourceAvatar({
    super.key,
    required this.name,
    this.icon,
    this.iconUrl,
    this.size = 40,
  });

  final String name;
  final IconData? icon;
  final String? iconUrl;
  final double size;

  static const List<Color> _tints = <Color>[
    Color(0xFF7C9CFF),
    Color(0xFF56C8A9),
    Color(0xFFFFB35C),
    Color(0xFFE17BFF),
    Color(0xFFFF7B8A),
    Color(0xFF62D4E8),
  ];

  Color get _tint {
    if (name.isEmpty) return _tints.first;
    final int hash =
        name.codeUnits.fold<int>(0, (int sum, int unit) => sum + unit);
    return _tints[hash % _tints.length];
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tint = _tint;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: palette.isLight ? 0.16 : 0.18),
        borderRadius: BorderRadius.circular(AppRadius.small),
        border: Border.all(color: tint.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: size * 0.5, color: tint)
          : Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Center(
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: AppText.rowTitle.copyWith(
                      color: tint,
                      fontSize: size * 0.42,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (iconUrl != null && iconUrl!.isNotEmpty)
                  Image.network(
                    iconUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) =>
                        const SizedBox.shrink(),
                  ),
              ],
            ),
    );
  }
}

/// Compact status badge used for ACTIVE, NSFW and update counts.
class SourcePill extends StatelessWidget {
  const SourcePill({
    super.key,
    required this.label,
    this.color,
    this.filled = true,
  });

  final String label;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color tone = color ?? palette.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? tone.withValues(alpha: 0.16) : AppColors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.badge),
        border: filled
            ? Border.all(color: tone.withValues(alpha: 0.3))
            : Border.all(color: tone.withValues(alpha: 0.55)),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppText.badge.copyWith(
          color: tone,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Pill search field shared by the source manager pages.
class SourceSearchField extends StatelessWidget {
  const SourceSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return TextField(
      key: const ValueKey<String>('source-search'),
      controller: controller,
      focusNode: focusNode,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: AppText.body.copyWith(color: palette.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppText.body.copyWith(color: palette.textTertiary),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 20,
          color: palette.textTertiary,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: palette.textTertiary,
                ),
              ),
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: palette.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: palette.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

/// Installed / Repositories tab pair with the reference underline.
class SourceUnderlineTabs extends StatelessWidget {
  const SourceUnderlineTabs({
    super.key,
    required this.installedSelected,
    required this.onChanged,
  });

  final bool installedSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _SourceUnderlineTab(
          key: const ValueKey<String>('source-tab-installed'),
          label: 'Installed',
          selected: installedSelected,
          onTap: () => onChanged(true),
        ),
        _SourceUnderlineTab(
          key: const ValueKey<String>('source-tab-repositories'),
          label: 'Repositories',
          selected: !installedSelected,
          onTap: () => onChanged(false),
        ),
      ],
    );
  }

  static Widget _underline(BuildContext context, bool selected) {
    final AppPalette palette = AppPalette.of(context);
    return AnimatedContainer(
      duration: AppDurations.fast,
      height: 3,
      width: selected ? 42 : 0,
      margin: const EdgeInsets.only(top: AppSpacing.x2),
      decoration: BoxDecoration(
        color: palette.accent,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

class _SourceUnderlineTab extends StatelessWidget {
  const _SourceUnderlineTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
          child: Column(
            children: <Widget>[
              Text(
                label,
                style: AppText.rowTitle.copyWith(
                  color: selected ? palette.textPrimary : palette.textTertiary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              SourceUnderlineTabs._underline(context, selected),
            ],
          ),
        ),
      ),
    );
  }
}

/// All / Streaming / Manga / Novel chip row used by Mangayomi.
class SourceKindChips extends StatelessWidget {
  const SourceKindChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final SourceKind? selected;
  final ValueChanged<SourceKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<(SourceKind?, String)> options = <(SourceKind?, String)>[
      (null, 'All'),
      (SourceKind.streaming, 'Streaming'),
      (SourceKind.manga, 'Manga'),
      (SourceKind.novel, 'Novel'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final (SourceKind? kind, String label) in options) ...<Widget>[
            InkWell(
              key: ValueKey<String>('source-kind-${kind?.name ?? 'all'}'),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () => onChanged(kind),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x2,
                ),
                decoration: BoxDecoration(
                  color: selected == kind
                      ? palette.accent.withValues(alpha: 0.18)
                      : palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected == kind
                        ? palette.accent.withValues(alpha: 0.45)
                        : palette.divider,
                  ),
                ),
                child: Text(
                  label,
                  style: AppText.chipLabel.copyWith(
                    color: selected == kind
                        ? palette.accent
                        : palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (kind != SourceKind.novel) const SizedBox(width: AppSpacing.x2),
          ],
        ],
      ),
    );
  }
}

/// Shared empty block for ecosystem and priority screens.
class SourceEmptyState extends StatelessWidget {
  const SourceEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x6,
          vertical: AppSpacing.x8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface,
                border: Border.all(color: palette.divider),
              ),
              child: Icon(icon, size: 28, color: palette.textTertiary),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.headline.copyWith(color: palette.textPrimary),
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: palette.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: AppSpacing.x4),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small rounded action used by repository rows.
class SourceActionButton extends StatelessWidget {
  const SourceActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ButtonStyle style = ButtonStyle(
      minimumSize: WidgetStateProperty.all<Size>(const Size(0, 34)),
      padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
        const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
      ),
      visualDensity: VisualDensity.compact,
      textStyle: WidgetStateProperty.all<TextStyle>(
        AppText.caption.copyWith(fontWeight: FontWeight.w600),
      ),
      backgroundColor: WidgetStateProperty.all<Color?>(
        filled ? palette.accent : AppColors.transparent,
      ),
      foregroundColor: WidgetStateProperty.all<Color?>(
        filled ? palette.onAccent : palette.textSecondary,
      ),
      side: filled
          ? null
          : WidgetStateProperty.all<BorderSide>(
              BorderSide(color: palette.divider),
            ),
      shape: WidgetStateProperty.all<OutlinedBorder>(
        RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small)),
      ),
    );
    final Widget child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 15),
              const SizedBox(width: 5),
              Text(label),
            ],
          );
    return filled
        ? FilledButton(style: style, onPressed: onPressed, child: child)
        : OutlinedButton(style: style, onPressed: onPressed, child: child);
  }
}

/// URL dialog used by every ecosystem's Add repository action.
///
/// [showDisclaimer] renders the compact scope note above the URL field; the
/// add-repository flow passes `true` only on the first open.
Future<String?> showSourceRepoDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String hint,
  String? initialValue,
  bool showDisclaimer = false,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) => _SourceRepoDialog(
      title: title,
      message: message,
      hint: hint,
      initialValue: initialValue,
      showDisclaimer: showDisclaimer,
    ),
  );
}

class _SourceRepoDialog extends StatefulWidget {
  const _SourceRepoDialog({
    required this.title,
    required this.message,
    required this.hint,
    this.initialValue,
    this.showDisclaimer = false,
  });

  final String title;
  final String message;
  final String hint;
  final String? initialValue;
  final bool showDisclaimer;

  @override
  State<_SourceRepoDialog> createState() => _SourceRepoDialogState();
}

class _SourceRepoDialogState extends State<_SourceRepoDialog> {
  late final TextEditingController _controller;
  String _value = '';

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue ?? '';
    _controller = TextEditingController(text: _value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _valid(String input) {
    final String trimmed = input.trim();
    if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) {
      return false;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    return uri != null && uri.host.contains('.') && trimmed.length > 10;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      surfaceTintColor: AppColors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.title, style: AppText.title),
              const SizedBox(height: AppSpacing.x3),
              Text(
                widget.message,
                style: AppText.body.copyWith(height: 1.45),
              ),
              const SizedBox(height: AppSpacing.x3),
              if (widget.showDisclaimer) ...<Widget>[
                const MovexaDisclaimer(
                  key: ValueKey<String>('source-repo-disclaimer'),
                  compact: true,
                ),
                const SizedBox(height: AppSpacing.x3),
              ],
              TextField(
                key: const ValueKey<String>('source-repo-url'),
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                onChanged: (String next) => setState(() => _value = next),
                decoration: InputDecoration(
                  labelText: widget.hint,
                  hintText: 'Repository URL',
                ),
              ),
              const SizedBox(height: AppSpacing.x5),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: AppSpacing.x3,
                overflowAlignment: OverflowBarAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: _valid(_value)
                        ? () => Navigator.of(context).pop(_value.trim())
                        : null,
                    child: const Text('Add'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const List<String> kSourceLanguages = <String>[
  'English',
  'Hindi',
  'Japanese',
  'Korean',
  'Chinese',
  'Spanish',
  'French',
  'German',
  'Italian',
  'Portuguese',
  'Russian',
  'Arabic',
  'Turkish',
  'Indonesian',
  'Thai',
  'Vietnamese',
  'Filipino',
  'Malay',
  'Bengali',
  'Tamil',
  'Telugu',
  'Urdu',
  'Dutch',
  'Polish',
  'Swedish',
  'Norwegian',
  'Danish',
  'Finnish',
  'Greek',
  'Hebrew',
];

/// Multi-select language sheet with the screenshot's "1 of N" header.
Future<Set<String>?> showSourceLanguageSheet(
  BuildContext context, {
  required Set<String> selected,
}) async {
  final AppPalette palette = AppPalette.of(context);
  final Set<String> draft = <String>{...selected};
  return showAppSheet<Set<String>>(
    context,
    title: 'Languages',
    child: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  '${draft.length} of ${kSourceLanguages.length}',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(<String>{...draft}),
                  child: const Text('Apply'),
                ),
              ],
            ),
            for (final String language in kSourceLanguages)
              CheckboxListTile(
                key: ValueKey<String>('source-language-$language'),
                value: draft.contains(language),
                onChanged: (bool? value) {
                  setState(() {
                    if (value ?? false) {
                      draft.add(language);
                    } else {
                      draft.remove(language);
                    }
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: palette.accent,
                contentPadding: EdgeInsets.zero,
                title: Text(language, style: AppText.rowTitle),
              ),
            const SizedBox(height: AppSpacing.x4),
          ],
        );
      },
    ),
  );
}

const List<(String, String)> kSourceRegions = <(String, String)>[
  ('IN', 'India'),
  ('US', 'United States'),
  ('GB', 'United Kingdom'),
  ('CA', 'Canada'),
  ('AU', 'Australia'),
  ('DE', 'Germany'),
  ('FR', 'France'),
  ('ES', 'Spain'),
  ('IT', 'Italy'),
  ('BR', 'Brazil'),
  ('MX', 'Mexico'),
  ('JP', 'Japan'),
  ('KR', 'South Korea'),
  ('SG', 'Singapore'),
  ('AE', 'United Arab Emirates'),
  ('ZA', 'South Africa'),
];

Future<String?> showSourceRegionSheet(
  BuildContext context, {
  required String selected,
}) {
  final AppPalette palette = AppPalette.of(context);
  return showAppSheet<String>(
    context,
    title: 'Streaming region',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final (String code, String name) in kSourceRegions)
          ListTile(
            key: ValueKey<String>('source-region-$code'),
            contentPadding: EdgeInsets.zero,
            title: Text(code, style: AppText.rowTitle),
            subtitle: Text(name, style: AppText.rowSubtitle),
            trailing: selected == code
                ? Icon(Icons.check_rounded, color: palette.accent)
                : null,
            onTap: () => Navigator.of(context).pop(code),
          ),
        const SizedBox(height: AppSpacing.x4),
      ],
    ),
  );
}

/// Per-source language, quality and filter sheet.
///
/// Values save immediately; the sheet only previews the current local state.
Future<void> showSourcePrefsSheet(
  BuildContext context, {
  required SourceLibrary library,
  required SourceEntry source,
}) {
  final AppPalette palette = AppPalette.of(context);
  final AppSettingsController settings = AppSettingsScope.of(context);
  final List<String> qualities = <String>['Auto', '1080p', '720p', '480p'];
  return showAppSheet<void>(
    context,
    title: 'Source preferences',
    child: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        final String language = library.sourceLanguage(source);
        final String quality = library.sourceQuality(source);
        final bool kidsMode = settings.profileKidsMode;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(source.name, style: AppText.title),
            const SizedBox(height: AppSpacing.x1),
            Text(
              '${source.kindLabel} · '
              '${library.repoById(source.repoId)?.name ?? source.version}',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
            const SizedBox(height: AppSpacing.x5),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('source-pref-language-$language'),
              initialValue: kSourceLanguages.contains(language)
                  ? language
                  : kSourceLanguages.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Language'),
              items: <DropdownMenuItem<String>>[
                for (final String item in kSourceLanguages)
                  DropdownMenuItem<String>(
                    value: item,
                    child: Text(item),
                  ),
              ],
              onChanged: (String? value) {
                if (value == null) return;
                library.setSourceLanguage(source, value);
                setState(() {});
              },
            ),
            const SizedBox(height: AppSpacing.x5),
            Text(
              'QUALITY',
              style: AppText.sectionOverline.copyWith(
                color: palette.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: <Widget>[
                for (final String item in qualities)
                  ChoiceChip(
                    key: ValueKey<String>('source-pref-quality-$item'),
                    label: Text(item),
                    selected: quality == item,
                    onSelected: (bool selected) {
                      if (!selected) return;
                      library.setSourceQuality(source, item);
                      setState(() {});
                    },
                  ),
              ],
            ),
            if (source.kind == SourceKind.streaming) ...<Widget>[
              const SizedBox(height: AppSpacing.x3),
              SwitchListTile(
                key: const ValueKey<String>('source-pref-dubbed'),
                contentPadding: EdgeInsets.zero,
                title: Text('Prefer dubbed audio', style: AppText.rowTitle),
                subtitle: Text(
                  'Use a dubbed stream when the source offers one.',
                  style: AppText.rowSubtitle,
                ),
                value: library.sourcePrefersDubbed(source),
                onChanged: (bool value) {
                  library.setSourcePrefersDubbed(source, value);
                  setState(() {});
                },
              ),
            ],
            const SizedBox(height: AppSpacing.x1),
            SwitchListTile(
              key: const ValueKey<String>('source-pref-adult'),
              contentPadding: EdgeInsets.zero,
              title: Text('Adult filter', style: AppText.rowTitle),
              subtitle: Text(
                kidsMode
                    ? 'Locked by Kids Mode in this profile.'
                    : 'Hide adult results from this source.',
                style: AppText.rowSubtitle,
              ),
              value: kidsMode ? true : library.sourceAdultFilter(source),
              onChanged: kidsMode
                  ? null
                  : (bool value) {
                      library.setSourceAdultFilter(source, value);
                      setState(() {});
                    },
            ),
            const SizedBox(height: AppSpacing.x4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey<String>('source-pref-reset'),
                onPressed: () {
                  library.resetSourcePrefs(source);
                  setState(() {});
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset source settings'),
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
          ],
        );
      },
    ),
  );
}

/// Read-only source details shown by the open action.
Future<void> showSourceDetailsDialog(
  BuildContext context, {
  required SourceEntry source,
  required SourceRepo? repo,
}) {
  final AppPalette palette = AppPalette.of(context);
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return Dialog(
        backgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(source.name, style: AppText.title),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  source.preview
                      ? 'Local preview source'
                      : '${source.kindLabel} source',
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
                const SizedBox(height: AppSpacing.x4),
                _SourceDetailLine(
                    label: 'Repository', value: repo?.name ?? source.repoId),
                _SourceDetailLine(label: 'Version', value: source.version),
                _SourceDetailLine(label: 'Language', value: source.language),
                if (source.domain != null)
                  _SourceDetailLine(label: 'Domain', value: source.domain!),
                if (source.description != null)
                  _SourceDetailLine(
                    label: 'About',
                    value: source.description!,
                  ),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  source.kind == SourceKind.manga ||
                          source.kind == SourceKind.novel
                      ? 'Source metadata is stored locally. Extension code is '
                          'not executed in this build; chapter pages open in '
                          "MOVEXA's built-in reader."
                      : 'Opening remote source pages is disabled in this local '
                          'build. No network request is made.',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _SourceDetailLine extends StatelessWidget {
  const _SourceDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
          Expanded(
            child: Text(value, style: AppText.rowSubtitle),
          ),
        ],
      ),
    );
  }
}
