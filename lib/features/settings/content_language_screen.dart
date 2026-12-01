import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import 'content_language_sheet.dart';

/// Settings > Content language (CR-30).
class ContentLanguageScreen extends StatelessWidget {
  const ContentLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('content-language-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: const Text('Content language')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.x3,
            AppSpacing.pageInset,
            AppSpacing.x8,
          ),
          children: <Widget>[
            Text(
              'Posters show this language when a dub or translation exists. '
              'Otherwise the badge falls back to DUB or SUB.',
              style: AppText.caption.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: AppSpacing.x3),
            ContentLanguageList(
              selected: settings.contentLanguage,
              onSelected: (String language) {
                settings.setContentLanguage(language);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text('Content language: $language')),
                  );
              },
            ),
          ],
        ),
      ),
    );
  }
}
