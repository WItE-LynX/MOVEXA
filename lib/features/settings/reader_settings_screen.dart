import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import 'tap_zones_screen.dart';

/// S33 - Reader settings (CR-43).
///
/// Only controls that both readers actually read are listed. Reader features
/// that need a remote source, page decoding or platform chrome are not shipped
/// as dead toggles.
class ReaderSettingsScreen extends StatelessWidget {
  const ReaderSettingsScreen({super.key});

  static const List<String> _extraKeys = <String>[
    'reader.manga.orientation',
    'reader.manga.imageScale',
    'reader.manga.background',
    'reader.manga.invertTapZones',
    'reader.manga.volumeKeys',
    'reader.manga.pageNumberOverlay',
    'reader.manga.keepScreenOn',
    'reader.manga.brightness',
    'reader.manga.colourFilter',
    'reader.manga.doublePageLandscape',
    'reader.manga.cropBorders',
    'reader.manga.fullscreen',
    'reader.manga.doubleTapZoom',
    'reader.manga.webtoonPadding',
    'reader.manga.tapZones',
    'reader.manga.invertTapZonesMode',
    'reader.manga.sidePadding',
    'reader.manga.smoothAutoScroll',
    'reader.manga.animatePageTransitions',
    'reader.manga.aiEnhance',
    'reader.manga.splitWidePages',
    'reader.manga.rotateWidePages',
    'reader.manga.disableZoomOut',
    'reader.manga.longStripGapCropBorders',
    'reader.manga.verticalNavigator',
    'reader.manga.cutoutArea',
    'reader.manga.actionsOnLongTap',
    'reader.manga.alwaysShowChapterTransition',
    'reader.manga.flashOnPageChange',
    'reader.manga.autoWebtoon',
    'reader.manga.customBrightness',
    'reader.manga.customColorFilter',
    'reader.manga.customGrayscale',
    'reader.manga.customInverted',
    'reader.novel.font',
    'reader.novel.paragraphSpacing',
    'reader.novel.margins',
    'reader.novel.alignment',
    'reader.novel.firstLineIndent',
    'reader.novel.bold',
    'reader.novel.brightness',
    'reader.novel.cutoutArea',
    'reader.novel.customBrightness',
    'reader.novel.customGrayscale',
    'reader.novel.customInverted',
    'reader.novel.scrollMode',
    'reader.novel.volumeKeys',
    'reader.novel.keepScreenOn',
    'reader.novel.orientation',
    'reader.novel.textDirection',
    'reader.novel.pageTurn',
    'reader.novel.fullscreen',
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
          'Manga and novel defaults return to long strip, fit width, dark theme, '
          '16 sp body and 1.5 line height; extended reader rows return to their '
          'stored defaults.',
      children: <Widget>[
        const InfoBanner(
          message: 'Every value on this page is read by the manga and novel '
              'readers. Changes apply the next time a chapter opens.',
        ),
        const SettingsSectionLabel('Manga'),
        SettingsCard(
          children: <Widget>[
            _SegmentedSetting<MangaDirection>(
              title: 'Default reading mode',
              subtitle: 'TachiyomiSY modes, shared by every title',
              options: const <SettingsSegmentedOption<MangaDirection>>[
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.leftToRight,
                  'Paged LTR',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.rightToLeft,
                  'Paged RTL',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.vertical,
                  'Paged vertical',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.longStrip,
                  'Long strip',
                ),
                SettingsSegmentedOption<MangaDirection>(
                  MangaDirection.longStripGaps,
                  'Long strip + gaps',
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
            _ReaderThemeSetting(
              title: 'Reader theme',
              subtitle: 'Background behind manga pages',
              value: settings.mangaTheme,
              onChanged: settings.setMangaTheme,
            ),
          ],
        ),
        const SettingsSectionLabel('Manga reading'),
        SettingsCard(
          children: <Widget>[
            _PrefSegmented(
              keyName: 'reader-manga-orientation',
              title: 'Rotation',
              subtitle: 'Default opens locked portrait',
              options: const <String>[
                'Portrait',
                'Free',
                'Landscape',
                'Locked portrait',
                'Locked landscape',
                'Reverse portrait',
                'System',
              ],
              value: settings.getPref<String>(
                'reader.manga.orientation',
                'Portrait',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.orientation',
                value,
              ),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-scale',
              title: 'Image scale',
              subtitle: 'How the page fits its viewport',
              options: const <String>[
                'Fit screen',
                'Fit width',
                'Fit height',
                'Original',
                'Smart fit',
              ],
              value: settings.getPref<String>(
                'reader.manga.imageScale',
                'Fit screen',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.manga.imageScale',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-ai-enhance',
              title: 'AI 4K image enhancer',
              subtitle: 'Upscale manga pages on-device with the bundled XLSR '
                  'model. Free, offline and cached locally.',
              value: settings.getPref<bool>('reader.manga.aiEnhance', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.aiEnhance', value),
            ),
            _PrefSegmented(
              keyName: 'reader-manga-background',
              title: 'Background colour',
              subtitle: 'Behind the page',
              options: const <String>['Black', 'Gray', 'White', 'Auto'],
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
              keyName: 'reader-manga-filter',
              title: 'Colour filter',
              subtitle: 'Tint the pages while reading',
              options: const <String>['None', 'Grayscale', 'Invert', 'Sepia'],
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
              keyName: 'reader-manga-double-page',
              title: 'Double-page landscape',
              subtitle: 'Pair facing pages when the phone is landscape',
              value: settings.getPref<bool>(
                'reader.manga.doublePageLandscape',
                false,
              ),
              onChanged: (bool value) => settings.setPrefBool(
                'reader.manga.doublePageLandscape',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-crop',
              title: 'Crop borders',
              subtitle: 'Zoom in to trim narrow page margins',
              value: settings.getPref<bool>('reader.manga.cropBorders', false),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.cropBorders', value),
            ),
            _PrefSwitch(
              keyName: 'reader-manga-fullscreen',
              title: 'Fullscreen',
              subtitle: 'Hide the status and navigation bars',
              value: settings.getPref<bool>('reader.manga.fullscreen', true),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.manga.fullscreen', value),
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
            _PrefSlider(
              keyName: 'reader-manga-webtoon-padding',
              title: 'Webtoon side padding',
              subtitle: 'Breathing room in vertical mode',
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
              incrementEnabled: settings.novelFontSize < 28,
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
              incrementEnabled: settings.novelLineHeight < 2.4,
            ),
            _ReaderThemeSetting(
              title: 'Reader theme',
              subtitle: 'Background and text colour',
              value: settings.novelTheme,
              onChanged: settings.setNovelTheme,
            ),
          ],
        ),
        const SettingsSectionLabel('Novel reading'),
        SettingsCard(
          children: <Widget>[
            _PrefChips(
              keyName: 'reader-novel-font',
              title: 'Font family',
              subtitle: 'Only bundled fonts are offered',
              options: const <String>[
                'System',
                'Inter',
                'Serif',
                'Nunito',
                'Noto Sans',
              ],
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
              min: 0,
              max: 48,
              divisions: 12,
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
            _PrefSegmented(
              keyName: 'reader-novel-direction',
              title: 'Text direction',
              subtitle: 'Auto follows the scripts in the chapter',
              options: const <String>['Auto', 'Left to right', 'Right to left'],
              value: settings.getPref<String>(
                'reader.novel.textDirection',
                'Auto',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.novel.textDirection',
                value,
              ),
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
            _PrefSwitch(
              keyName: 'reader-novel-page-turn',
              title: 'Paper page turn',
              subtitle: 'Fold pages when reading in paged mode',
              value: settings.getPref<bool>('reader.novel.pageTurn', true),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.novel.pageTurn', value),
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
              title: 'Rotation',
              subtitle: 'Default opens locked portrait',
              options: const <String>[
                'Portrait',
                'Free',
                'Landscape',
                'Locked portrait',
                'Locked landscape',
                'Reverse portrait',
                'System',
              ],
              value: settings.getPref<String>(
                'reader.novel.orientation',
                'Portrait',
              ),
              onChanged: (String value) => settings.setPrefString(
                'reader.novel.orientation',
                value,
              ),
            ),
            _PrefSwitch(
              keyName: 'reader-novel-fullscreen',
              title: 'Fullscreen',
              subtitle: 'Hide the status and navigation bars',
              value: settings.getPref<bool>('reader.novel.fullscreen', true),
              onChanged: (bool value) =>
                  settings.setPrefBool('reader.novel.fullscreen', value),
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
          'Manga defaults: long strip, fit width, dark. Novel defaults: 16 sp, '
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
    final String family =
        settings.getPref<String>('reader.novel.font', 'System');
    final String? font = family == 'System' ? null : family;
    final bool justify =
        settings.getPref<String>('reader.novel.alignment', 'Left') == 'Justify';
    final bool bold = settings.getPref<bool>('reader.novel.bold', false);
    final bool indent =
        settings.getPref<bool>('reader.novel.firstLineIndent', false);
    final double spacing =
        settings.getPref<double>('reader.novel.paragraphSpacing', 0.8);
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
            '${indent ? '\u3000\u3000' : ''}The ship had been travelling for '
            'two hundred years, and the window still showed the same patient '
            'dark.',
            textAlign: justify ? TextAlign.justify : TextAlign.left,
            style: TextStyle(
              color: theme.foreground,
              fontFamily: font,
              fontSize: settings.novelFontSize,
              height: settings.novelLineHeight,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          SizedBox(height: settings.novelFontSize * spacing),
          Text(
            '${indent ? '\u3000\u3000' : ''}A second paragraph shows the '
            'spacing and alignment without leaving this page.',
            textAlign: justify ? TextAlign.justify : TextAlign.left,
            style: TextStyle(
              color: theme.foreground,
              fontFamily: font,
              fontSize: settings.novelFontSize,
              height: settings.novelLineHeight,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderThemeSetting extends StatelessWidget {
  const _ReaderThemeSetting({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final ReaderTheme value;
  final ValueChanged<ReaderTheme> onChanged;

  static const Map<ReaderTheme, String> _labels = <ReaderTheme, String>{
    ReaderTheme.dark: 'Dark',
    ReaderTheme.black: 'Black',
    ReaderTheme.sepia: 'Sepia',
    ReaderTheme.gray: 'Gray',
    ReaderTheme.paper: 'Paper',
    ReaderTheme.light: 'Light',
  };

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
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final ReaderTheme theme in ReaderTheme.values)
                ChoiceChip(
                  key: ValueKey<String>('reader-theme-${theme.name}'),
                  label: Text(_labels[theme]!),
                  avatar: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: theme.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.divider),
                    ),
                  ),
                  selected: theme == value,
                  showCheckmark: false,
                  onSelected: (_) => onChanged(theme),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrefChips extends StatelessWidget {
  const _PrefChips({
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
      key: ValueKey<String>(keyName),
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
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final String option in options)
                ChoiceChip(
                  key: ValueKey<String>('$keyName-$option'),
                  label: Text(option),
                  selected: option == value,
                  showCheckmark: false,
                  onSelected: (_) => onChanged(option),
                ),
            ],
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
