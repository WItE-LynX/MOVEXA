import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

class SigningInfoScreen extends StatelessWidget {
  const SigningInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: 'Release signing',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: const <Widget>[
          InfoBanner(
            message: 'Release signing is read from android/key.properties. The '
                'real file is intentionally not created in this scaffold.',
          ),
          SettingsSectionLabel('Setup'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.file_copy_outlined,
                title: '1. Copy the example',
                subtitle: 'android/key.properties.example → '
                    'android/key.properties',
              ),
              SettingsTile(
                icon: Icons.key_outlined,
                title: '2. Fill in the four values',
                subtitle: 'storeFile, storePassword, keyAlias, keyPassword',
              ),
              SettingsTile(
                icon: Icons.lock_outline,
                title: '3. Keep it out of Git',
                subtitle: 'key.properties, *.jks and *.keystore are ignored',
              ),
            ],
          ),
          InfoBanner(
            message: 'Without android/key.properties, release builds fall back '
                'to debug signing. Create the file before producing a '
                'production release.',
          ),
          InfoBanner(
            message: 'No keystore is read, copied or printed by this app or by '
                'the Phase 0 setup.',
          ),
        ],
      ),
    );
  }
}
