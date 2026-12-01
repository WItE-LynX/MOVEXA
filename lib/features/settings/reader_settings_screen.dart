import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'tap_zones_screen.dart';

class ReaderSettingsScreen extends StatelessWidget {
  const ReaderSettingsScreen({super.key});

  static const List<String> _extraKeys = <String>[
    'reader.manga.orientation',
    'reader.manga.layout',
    'reader.manga.imageScale',
    'reader.manga.zoomStart',
    'reader.manga.cropBorders',
    'reader.manga.background',
    'reader.manga.invertTapZones',
    'reader.manga.volumeKeys',
    'reader.manga.pageNumberOverlay',
    'reader.manga.pageTransition',
    'reader.manga.keepScreenOn',
    'reader.manga.brightness',
    'reader.manga.colourFilter',
    'reader.manga.grayscale',
    'reader.manga.invert',
    'reader.manga.doubleTapZoom',
    'reader.manga.systemBars',
    'reader.manga.preloadCount',
    'reader.manga.dataSaver',
    'reader.manga.webtoonPadding',
    'reader.manga.autoScrollSpeed',
    'reader.manga.chapterTransition',
    'reader.manga.rememberPerTitle',
    'reader.manga.skipRead',
    'reader.novel.font',
    'reader.novel.paragraphSpacing',
    'reader.novel.margins',
    'reader.novel.alignment',
    'reader.novel.firstLineIndent',
    'reader.novel.bold',
    'reader.novel.brightness',
    'reader.novel.scrollMode',
    'reader.novel.pageTurn',
    'reader.novel.volumeKeys',
    'reader.novel.keepScreenOn',
    'reader.novel.orientation',
    'reader.novel.autoScrollSpeed',
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Reader settings',
      onReset: () {
        settings.resetReader();
        settings.resetPrefs(_extraKeys);
      },
      resetMessage:
          'Manga and novel defaults return to vertical, fit width, dark theme, '
          '16 sp body and 1.5 line height; extended reader rows return to '
          'their stored defaults.',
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
        const SettingsSectionLabel('Manga reading'),
        SettingsCard(
          children: <Widget>[
            _PrefSegmented(
              keyName: 'reader-manga-orientation',
              title: 'Orientation',
              subtitle: 'Auto follows the device sensor',
              options: const <String>[
                'Auto',
                'Portrait',
                'Landscape',
                'System'
              ],
              value: settings.getPref<String>(
                'reader.manga.orientation',
                'System',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.orientation',
                value,
              ),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-layout',
              title: 'Page layout',
              subtitle: 'How many pages are drawn at once',
              options: const <String>['Single', 'Double', 'Auto'],
              value: settings.getPref<String>('reader.manga.layout', 'Single'),
              onChanged: (String value) =>
                  settings.setPrefString('reader.manga.layout', value),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-scale',
              title: 'Image scale',
              subtitle: 'How the page fills the viewport',
              options: const <String>[
                'Fit screen',
                'Fit width',
                'Fit height',
                'Original',
                'Smart fit',
              ],
              value: settings.getPref<String>(
                'reader.manga.imageScale',
                'Fit width',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.imageScale',
                value,
              ),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-zoom-start',
              title: 'Zoom start',
              subtitle: 'Initial zoom when a page opens',
              options: const <String>['Fit', 'Top left', 'Top right', 'Centre'],
              value: settings.getPref<String>(
                'reader.manga.zoomStart',
                'Fit',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.zoomStart',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-crop',
              title: 'Crop borders',
              subtitle: 'Trim white page margins',
              value: settings.getPref<bool>('reader.manga.cropBorders', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.cropBorders', value),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-background',
              title: 'Background colour',
              subtitle: 'Behind the page',
              options: const <String>['Black', 'White', 'Grey', 'Auto'],
              value: settings.getPref<String>(
                'reader.manga.background',
                'Black',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.background',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-invert-taps',
              title: 'Invert tap zones',
              subtitle: 'Swap previous and next actions',
              value: settings.getPref<bool>(
                'reader.manga.invertTapZones',
                false,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.manga.invertTapZones',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-volume-keys',
              title: 'Volume-key navigation',
              subtitle: 'Use the volume buttons to turn pages',
              value: settings.getPref<bool>('reader.manga.volumeKeys', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.volumeKeys', value),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-page-overlay',
              title: 'Page number overlay',
              subtitle: 'Show the current page while reading',
              value: settings.getPref<bool>(
                'reader.manga.pageNumberOverlay',
                true,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.manga.pageNumberOverlay',
                value,
              ),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-transition',
              title: 'Page transition',
              subtitle: 'Animation between pages',
              options: const <String>['None', 'Fade', 'Slide', 'Curl'],
              value: settings.getPref<String>(
                'reader.manga.pageTransition',
                'Slide',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.pageTransition',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-keep-screen',
              title: 'Keep screen on',
              subtitle: 'Prevent sleep while reading',
              value: settings.getPref<bool>(
                'reader.manga.keepScreenOn',
                true,
              ),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.keepScreenOn', value),
            ),
            _PrefSlider(
              keyName: 'reader-manga-brightness',
              title: 'Brightness override',
              subtitle: '0 uses the system brightness',
              value: settings.getPref<double>('reader.manga.brightness', 0),
              min: 0,
              max: 1,
              divisions: 10,
              label: (double value) =>
                  value <= 0 ? 'System' : '${(value * 100).round()}%',
              onChanged: (double value) =>
                  settings.setPrefDouble('reader.manga.brightness', value),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-colour-filter',
              title: 'Colour filter',
              subtitle: 'Tint the page',
              options: const <String>['None', 'Sepia', 'Night', 'Custom'],
              value: settings.getPref<String>(
                'reader.manga.colourFilter',
                'None',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.colourFilter',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-grayscale',
              title: 'Grayscale',
              subtitle: 'Remove colour from pages',
              value: settings.getPref<bool>('reader.manga.grayscale', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.grayscale', value),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-invert',
              title: 'Invert colours',
              subtitle: 'Useful for night reading',
              value: settings.getPref<bool>('reader.manga.invert', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.invert', value),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-double-tap',
              title: 'Double-tap zoom',
              subtitle: 'Double tap to zoom into a panel',
              value: settings.getPref<bool>(
                'reader.manga.doubleTapZoom',
                true,
              ),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.doubleTapZoom', value),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-system-bars',
              title: 'System bars',
              subtitle: 'Show or hide status and navigation bars',
              options: const <String>['Show', 'Hide', 'Auto'],
              value: settings.getPref<String>(
                'reader.manga.systemBars',
                'Auto',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.systemBars',
                value,
              ),
            ),
            _PrefSlider(
              keyName: 'reader-manga-preload',
              title: 'Preload pages',
              subtitle: 'Pages decoded ahead of the current one',
              value: settings
                  .getPref<int>('reader.manga.preloadCount', 3)
                  .toDouble(),
              min: 0,
              max: 8,
              divisions: 8,
              label: (double value) => '${value.round()} pages',
              onChanged: (double value) => settings.setPrefInt(
                  'reader.manga.preloadCount', value.round()),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-data-saver',
              title: 'Data saver',
              subtitle: 'Prefer smaller chapter images',
              value: settings.getPref<bool>('reader.manga.dataSaver', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.dataSaver', value),
            ),
            _PrefSlider(
              keyName: 'reader-manga-webtoon-padding',
              title: 'Webtoon side padding',
              subtitle: 'Breathing room in continuous mode',
              value: settings.getPref<double>(
                'reader.manga.webtoonPadding',
                0,
              ),
              min: 0,
              max: 32,
              divisions: 8,
              label: (double value) => '${value.round()} dp',
              onChanged: (double value) => settings.setPrefDouble(
                'reader.manga.webtoonPadding',
                value,
              ),
            ),
            _PrefSlider(
              keyName: 'reader-manga-auto-scroll',
              title: 'Auto-scroll speed',
              subtitle: '0 turns auto-scroll off',
              value: settings.getPref<double>(
                'reader.manga.autoScrollSpeed',
                0,
              ),
              min: 0,
              max: 10,
              divisions: 10,
              label: (double value) =>
                  value <= 0 ? 'Off' : '${value.toStringAsFixed(0)}/10',
              onChanged: (double value) => settings.setPrefDouble(
                'reader.manga.autoScrollSpeed',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-chapter-transition',
              title: 'Chapter transition pages',
              subtitle: 'Show an end-of-chapter card',
              value: settings.getPref<bool>(
                'reader.manga.chapterTransition',
                true,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.manga.chapterTransition',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-remember-title',
              title: 'Remember mode per title',
              subtitle: 'A title can override the global reading mode',
              value: settings.getPref<bool>(
                'reader.manga.rememberPerTitle',
                true,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.manga.rememberPerTitle',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-skip-read',
              title: 'Skip chapters already read',
              subtitle: 'Jump to the next unread chapter',
              value: settings.getPref<bool>('reader.manga.skipRead', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.skipRead', value),
            ),
          ],
        ),
        const SettingsSectionLabel('Novel reading'),
        SettingsCard(
          children: <Widget>[
            _PrefSegmented(
              keyName: 'reader-novel-font',
              title: 'Font family',
              subtitle: 'Only bundled fonts are offered',
              options: const <String>['System', 'Inter', 'Nunito', 'Noto Sans'],
              value: settings.getPref<String>('reader.novel.font', 'System'),
              onChanged: (String value) =>
                  settings.setPrefString('reader.novel.font', value),
            ),
            _PrefSlider(
              keyName: 'reader-novel-paragraph',
              title: 'Paragraph spacing',
              subtitle: 'Space between paragraphs',
              value: settings.getPref<double>(
                'reader.novel.paragraphSpacing',
                0.8,
              ),
              min: 0,
              max: 2,
              divisions: 10,
              label: (double value) => '${value.toStringAsFixed(1)} em',
              onChanged: (double value) => settings.setPrefDouble(
                'reader.novel.paragraphSpacing',
                value,
              ),
            ),
            _PrefSlider(
              keyName: 'reader-novel-margins',
              title: 'Margins',
              subtitle: 'Side margins around the text',
              value: settings.getPref<double>('reader.novel.margins', 28),
              min: 12,
              max: 48,
              divisions: 9,
              label: (double value) => '${value.round()} dp',
              onChanged: (double value) =>
                  settings.setPrefDouble('reader.novel.margins', value),
            ),
            _PrefSegmented(
              keyName: 'reader-novel-alignment',
              title: 'Alignment',
              subtitle: 'Text alignment',
              options: const <String>['Left', 'Justify'],
              value: settings.getPref<String>('reader.novel.alignment', 'Left'),
              onChanged: (String value) =>
                  settings.setPrefString('reader.novel.alignment', value),
            ),
            _PrefSwitch(
              keyName: 'reader-novel-indent',
              title: 'First-line indent',
              subtitle: 'Indent the first line of each paragraph',
              value: settings.getPref<bool>(
                'reader.novel.firstLineIndent',
                false,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.novel.firstLineIndent',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-novel-bold',
              title: 'Bold text',
              subtitle: 'Use a heavier body weight',
              value: settings.getPref<bool>('reader.novel.bold', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.novel.bold', value),
            ),
            _PrefSlider(
              keyName: 'reader-novel-brightness',
              title: 'Brightness override',
              subtitle: '0 uses the system brightness',
              value: settings.getPref<double>('reader.novel.brightness', 0),
              min: 0,
              max: 1,
              divisions: 10,
              label: (double value) =>
                  value <= 0 ? 'System' : '${(value * 100).round()}%',
              onChanged: (double value) =>
                  settings.setPrefDouble('reader.novel.brightness', value),
            ),
            _PrefSegmented(
              keyName: 'reader-novel-scroll',
              title: 'Reading mode',
              subtitle: 'Scroll or page through a chapter',
              options: const <String>['Scroll', 'Paged'],
              value:
                  settings.getPref<String>('reader.novel.scrollMode', 'Scroll'),
              onChanged: (String value) =>
                  settings.setPrefString('reader.novel.scrollMode', value),
            ),
            _PrefSegmented(
              keyName: 'reader-novel-page-turn',
              title: 'Page-turn animation',
              subtitle: 'Used in paged mode',
              options: const <String>['None', 'Fade', 'Slide', 'Curl'],
              value: settings.getPref<String>('reader.novel.pageTurn', 'Slide'),
              onChanged: (String value) =>
                  settings.setPrefString('reader.novel.pageTurn', value),
            ),
            _PrefSwitch(
              keyName: 'reader-novel-volume-keys',
              title: 'Volume-key navigation',
              subtitle: 'Use the volume buttons to turn pages',
              value: settings.getPref<bool>('reader.novel.volumeKeys', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.novel.volumeKeys', value),
            ),
            _PrefSwitch(
              keyName: 'reader-novel-keep-screen',
              title: 'Keep screen on',
              subtitle: 'Prevent sleep while reading',
              value: settings.getPref<bool>(
                'reader.novel.keepScreenOn',
                true,
              ),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.novel.keepScreenOn', value),
            ),
            _PrefSegmented(
              keyName: 'reader-novel-orientation',
              title: 'Orientation',
              subtitle: 'Auto follows the device sensor',
              options: const <String>[
                'Auto',
                'Portrait',
                'Landscape',
                'System'
              ],
              value: settings.getPref<String>(
                'reader.novel.orientation',
                'System',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.novel.orientation',
                value,
              ),
            ),
            _PrefSlider(
              keyName: 'reader-novel-auto-scroll',
              title: 'Auto-scroll speed',
              subtitle: '0 turns auto-scroll off',
              value: settings.getPref<double>(
                'reader.novel.autoScrollSpeed',
                0,
              ),
              min: 0,
              max: 10,
              divisions: 10,
              label: (double value) =>
                  value <= 0 ? 'Off' : '${value.toStringAsFixed(0)}/10',
              onChanged: (double value) => settings.setPrefDouble(
                'reader.novel.autoScrollSpeed',
                value,
              ),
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

class _PrefSegmented extends StatelessWidget {
  const _PrefSegmented({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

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
          SettingsSegmented<String>(
            key: ValueKey<String>(keyName),
            options: <SettingsSegmentedOption<String>>[
              for (final String option in options)
                SettingsSegmentedOption<String>(option, option),
            ],
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PrefSwitch extends StatelessWidget {
  const _PrefSwitch({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SettingsSwitchTile(
      key: ValueKey<String>(keyName),
      icon: Icons.tune_rounded,
      title: title,
      subtitle: subtitle,
      value: value,
      onChanged: onChanged,
    );
  }
}

class _PrefSlider extends StatelessWidget {
  const _PrefSlider({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x5,
        AppSpacing.x4,
        AppSpacing.x5,
        AppSpacing.x2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(title, style: AppText.rowLabel)),
              Text(
                label(value),
                style: AppText.rowSubtitle.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
          Slider(
            key: ValueKey<String>(keyName),
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: label(value),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
