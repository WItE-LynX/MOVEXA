import 'package:flutter/material.dart';

import '../../core/content/languages.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';

/// CR-30 first-launch and Settings language picker.
///
/// The list is local and complete: 25 common languages first, then the rest of
/// the alphabetical set with native names. Search matches either script.
class ContentLanguageList extends StatefulWidget {
  const ContentLanguageList({
    super.key,
    required this.selected,
    required this.onSelected,
    this.autofocus = false,
    this.showHeaders = true,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final bool autofocus;
  final bool showHeaders;

  @override
  State<ContentLanguageList> createState() => _ContentLanguageListState();
}

class _ContentLanguageListState extends State<ContentLanguageList> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<ContentLanguage> matches = searchContentLanguages(_query);
    final Set<String> commonNames = <String>{
      for (final ContentLanguage language in kCommonContentLanguages)
        language.name,
    };
    final List<ContentLanguage> common = <ContentLanguage>[
      for (final ContentLanguage language in matches)
        if (commonNames.contains(language.name)) language,
    ];
    final List<ContentLanguage> more = <ContentLanguage>[
      for (final ContentLanguage language in matches)
        if (!commonNames.contains(language.name)) language,
    ];

    Widget row(ContentLanguage language) {
      final bool selected = language.name == widget.selected;
      return ListTile(
        key: ValueKey<String>('content-language-${language.name}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 0),
        dense: true,
        title: Text(
          language.name,
          style: AppText.body.copyWith(
            color: palette.textPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: language.nativeName == language.name
            ? null
            : Text(
                language.nativeName,
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                ),
              ),
        trailing:
            selected ? Icon(Icons.check_rounded, color: palette.accent) : null,
        onTap: () => widget.onSelected(language.name),
      );
    }

    Widget header(String label) {
      if (!widget.showHeaders) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.x3),
        child: Text(label, style: AppText.overline),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('content-language-search'),
          controller: _controller,
          autofocus: widget.autofocus,
          onChanged: (String value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: 'Search languages',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x6),
            child: Center(
              child: Text(
                'No language matches “$_query”.',
                style: AppText.body.copyWith(color: palette.textSecondary),
              ),
            ),
          )
        else ...<Widget>[
          if (common.isNotEmpty) header('Common languages'),
          for (final ContentLanguage language in common) row(language),
          if (more.isNotEmpty) header('All languages'),
          for (final ContentLanguage language in more) row(language),
        ],
      ],
    );
  }
}

/// First-launch sheet. Skip keeps English and marks the prompt answered.
Future<void> showContentLanguageSheet(
  BuildContext context, {
  bool firstLaunch = false,
}) {
  final AppSettingsController settings = AppSettingsScope.of(context);
  return showAppSheet<void>(
    context,
    title: firstLaunch ? 'Choose your content language' : 'Content language',
    glass: true,
    child: Builder(
      builder: (BuildContext sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (firstLaunch) ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Pick the language you want poster badges to prefer. '
                      'A poster shows its badge at the top right only when an '
                      'installed source confirms that audio; titles keep their '
                      'original names. You can change this any time in '
                      'Settings > Content language.',
                      style: AppText.caption.copyWith(
                        color: AppPalette.of(sheetContext).textTertiary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  TextButton(
                    key: const ValueKey<String>('content-language-skip'),
                    onPressed: () {
                      settings.skipContentLanguage();
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('Skip'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x2),
            ],
            ContentLanguageList(
              selected: settings.contentLanguage,
              onSelected: (String language) {
                settings.setContentLanguage(language);
                Navigator.of(sheetContext).pop();
              },
            ),
            const SizedBox(height: AppSpacing.x2),
          ],
        );
      },
    ),
  );
}
