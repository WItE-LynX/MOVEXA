import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'tap_zones_screen.dart';

class ReaderSettingsScreen extends StatelessWidget {
  const ReaderSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Reader settings',
      onReset: settings.resetReader,
      resetMessage:
          'Manga and novel defaults return to vertical, fit width, dark theme, '
          '16 sp body and 1.5 line height.',
      children: <Widget>[
        const InfoBanner(
          message: 'These are the default reading preferences for the manga '
              'and novel readers. The readers arrive in a later phase; the '
              'values are saved now.',
        ),
        const SettingsSectionLabel('Manga'),
        SettingsCard(
          children: <Widget>[
            _SegmentedSetting<MangaDirection>(
              title: 'Reading direction',
              subtitle: 'Vertical webtoon or horizontal pages',
              options: const <SettingsSegmentedOption<MangaDirection>>[
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.vertical,
                  'Vertical',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.leftToRight,
                  'Left → right',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.rightToLeft,
                  'Right → left',
                ),
              ],
              value: settings.mangaDirection,
              onChanged: settings.setMangaDirection,
            ),
            _SegmentedSetting<ReaderFit>(
              title: 'Page fit',
              subtitle: 'How a page fills the screen',
              options: const <SettingsSegmentedOption<ReaderFit>>[
                SettingsSegmentedOption<ReaderFit>(ReaderFit.width, 'Width'),
                SettingsSegmentedOption<ReaderFit>(ReaderFit.height, 'Height'),
                SettingsSegmentedOption<ReaderFit>(
                  ReaderFit.original,
                  'Original',
                ),
              ],
              value: settings.mangaFit,
              onChanged: settings.setMangaFit,
            ),
            _SegmentedSetting<ReaderTheme>(
              title: 'Reader theme',
              subtitle: 'Background behind manga pages',
              options: const <SettingsSegmentedOption<ReaderTheme>>[
                SettingsSegmentedOption<ReaderTheme>(ReaderTheme.dark, 'Dark'),
                SettingsSegmentedOption<ReaderTheme>(
                  ReaderTheme.sepia,
                  'Sepia',
                ),
                SettingsSegmentedOption<ReaderTheme>(
                  ReaderTheme.light,
                  'Light',
                ),
              ],
              value: settings.mangaTheme,
              onChanged: settings.setMangaTheme,
            ),
          ],
        ),
        const SettingsSectionLabel('Novel'),
        SettingsCard(
          children: <Widget>[
            SettingsStepperTile(
              icon: Icons.format_size_rounded,
              title: 'Font size',
              subtitle: 'Novel body text',
              valueLabel: '${settings.novelFontSize.toStringAsFixed(0)} sp',
              onDecrement: () => settings.setNovelFontSize(
                settings.novelFontSize - 1,
              ),
              onIncrement: () => settings.setNovelFontSize(
                settings.novelFontSize + 1,
              ),
              decrementEnabled: settings.novelFontSize > 12,
              incrementEnabled: settings.novelFontSize < 24,
            ),
            SettingsStepperTile(
              icon: Icons.format_line_spacing_rounded,
              title: 'Line height',
              subtitle: 'Space between lines',
              valueLabel: settings.novelLineHeight.toStringAsFixed(1),
              onDecrement: () => settings.setNovelLineHeight(
                settings.novelLineHeight - 0.1,
              ),
              onIncrement: () => settings.setNovelLineHeight(
                settings.novelLineHeight + 0.1,
              ),
              decrementEnabled: settings.novelLineHeight > 1.2,
              incrementEnabled: settings.novelLineHeight < 2.2,
            ),
            _SegmentedSetting<ReaderTheme>(
              title: 'Reader theme',
              subtitle: 'Background and text colour',
              options: const <SettingsSegmentedOption<ReaderTheme>>[
                SettingsSegmentedOption<ReaderTheme>(ReaderTheme.dark, 'Dark'),
                SettingsSegmentedOption<ReaderTheme>(
                  ReaderTheme.sepia,
                  'Sepia',
                ),
                SettingsSegmentedOption<ReaderTheme>(
                  ReaderTheme.light,
                  'Light',
                ),
              ],
              value: settings.novelTheme,
              onChanged: settings.setNovelTheme,
            ),
          ],
        ),
        const SettingsSectionLabel('Preview'),
        _NovelPreview(settings: settings),
        const SizedBox(height: AppSpacing.x4),
        const SettingsSectionLabel('Tap zones'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              icon: Icons.touch_app_outlined,
              title: 'Reader tap zones',
              subtitle: 'Left, centre and right actions',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TapZonesScreen(),
                ),
              ),
            ),
          ],
        ),
        Text(
          'Manga defaults: vertical, fit width, dark. Novel defaults: 16 sp, '
          '1.5 line height, dark.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _SegmentedSetting<T> extends StatelessWidget {
  const _SegmentedSetting({
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final List<SettingsSegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppText.rowLabel),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.x3),
          SettingsSegmented<T>(
            options: options,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _NovelPreview extends StatelessWidget {
  const _NovelPreview({required this.settings});

  final AppSettingsController settings;

  @override
  Widget build(BuildContext context) {
    final ReaderTheme theme = settings.novelTheme;
    final String? font =
        settings.fontFamily == 'System' ? null : settings.fontFamily;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppPalette.of(context).divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Chapter 1 · The long orbit',
            style: AppText.caption.copyWith(
              color: theme.foreground.withValues(alpha: 0.7),
              fontFamily: font,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'The ship had been travelling for two hundred years, and the '
            'window still showed the same patient dark.',
            style: TextStyle(
              color: theme.foreground,
              fontFamily: font,
              fontSize: settings.novelFontSize,
              height: settings.novelLineHeight,
            ),
          ),
        ],
      ),
    );
  }
}
