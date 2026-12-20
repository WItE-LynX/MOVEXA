// TachiyomiSY-shaped in-reader settings sheet.
//
// The shell is deliberately identical for manga and novel: a full-width dark
// sheet with three tabs, wrap chips, square check rows and a thin slider. The
// rows inside change with the medium, never the vocabulary or the spacing.
//
// Manga mirrors the TachiyomiSY screenshots: Reading mode, General and Custom
// filter. Novel uses the same three tabs for text preferences.

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import 'reader_prefs.dart';

enum ReaderSettingsKind { manga, novel }

enum ReaderSettingsTab { readingMode, general, customFilter }

const Color _kSheetBg = Color(0xFF211A38);
const Color _kSheetText = Color(0xFFF4F1FF);
const Color _kSheetMuted = Color(0xFFB9B3CC);
const Color _kChipBorder = Color(0x33FFFFFF);
const Color _kTrack = Color(0xFF3A3159);

const Map<ReaderTheme, String> _themeLabels = <ReaderTheme, String>{
  ReaderTheme.dark: 'Dark',
  ReaderTheme.black: 'Black',
  ReaderTheme.sepia: 'Sepia',
  ReaderTheme.gray: 'Gray',
  ReaderTheme.paper: 'Paper',
  ReaderTheme.light: 'Light',
};

String readerThemeLabel(ReaderTheme theme) => _themeLabels[theme] ?? theme.name;

/// Opens the shared in-reader settings sheet. [onChanged] runs after every edit
/// so the reader underneath re-styles live.
Future<void> showReaderSettingsSheet({
  required BuildContext context,
  required AppSettingsController settings,
  required ReaderSettingsKind kind,
  required VoidCallback onChanged,
  String seriesId = '',
  ReaderSettingsTab initialTab = ReaderSettingsTab.readingMode,
  VoidCallback? onTranslation,
  bool translationOn = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: false,
    builder: (BuildContext ctx) => _ReaderSettingsSheet(
      settings: settings,
      kind: kind,
      seriesId: seriesId,
      initialTab: initialTab,
      onChanged: onChanged,
      onTranslation: onTranslation,
      translationOn: translationOn,
    ),
  );
}

class _ReaderSettingsSheet extends StatefulWidget {
  const _ReaderSettingsSheet({
    required this.settings,
    required this.kind,
    required this.seriesId,
    required this.initialTab,
    required this.onChanged,
    required this.onTranslation,
    required this.translationOn,
  });

  final AppSettingsController settings;
  final ReaderSettingsKind kind;
  final String seriesId;
  final ReaderSettingsTab initialTab;
  final VoidCallback onChanged;
  final VoidCallback? onTranslation;
  final bool translationOn;

  @override
  State<_ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<_ReaderSettingsSheet> {
  late ReaderSettingsTab _tab = widget.initialTab;

  void _apply(VoidCallback change) {
    change();
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.sizeOf(context).height * 0.84;
    return Container(
      key: const ValueKey<String>('reader-sheet'),
      height: height,
      decoration: const BoxDecoration(
        color: _kSheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: _kSheetMuted.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _TabBar(
              selected: _tab,
              onSelect: (ReaderSettingsTab tab) => setState(() => _tab = tab),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey<String>('reader-sheet-scroll'),
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                child: widget.kind == ReaderSettingsKind.manga
                    ? _MangaTabContent(
                        tab: _tab,
                        settings: widget.settings,
                        seriesId: widget.seriesId,
                        apply: _apply,
                        onTranslation: widget.onTranslation,
                        translationOn: widget.translationOn,
                      )
                    : _NovelTabContent(
                        tab: _tab,
                        settings: widget.settings,
                        apply: _apply,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect});

  final ReaderSettingsTab selected;
  final ValueChanged<ReaderSettingsTab> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: Row(
        children: <Widget>[
          _tab('Reading mode', ReaderSettingsTab.readingMode, 'reading'),
          _tab('General', ReaderSettingsTab.general, 'general'),
          _tab('Custom filter', ReaderSettingsTab.customFilter, 'filter'),
        ],
      ),
    );
  }

  Widget _tab(String label, ReaderSettingsTab tab, String keyName) {
    final bool active = tab == selected;
    return Expanded(
      child: InkWell(
        key: ValueKey<String>('reader-sheet-tab-$keyName'),
        onTap: () => onSelect(tab),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: active ? AppColors.accent : _kSheetText,
                  fontSize: 15,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: active ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MangaTabContent extends StatelessWidget {
  const _MangaTabContent({
    required this.tab,
    required this.settings,
    required this.seriesId,
    required this.apply,
    required this.onTranslation,
    required this.translationOn,
  });

  final ReaderSettingsTab tab;
  final AppSettingsController settings;
  final String seriesId;
  final void Function(VoidCallback) apply;
  final VoidCallback? onTranslation;
  final bool translationOn;

  @override
  Widget build(BuildContext context) {
    return switch (tab) {
      ReaderSettingsTab.readingMode => _readingMode(context),
      ReaderSettingsTab.general => _general(context),
      ReaderSettingsTab.customFilter => _customFilter(context),
    };
  }

  Widget _readingMode(BuildContext context) {
    final String mode = mangaModeChipValue(settings, seriesId);
    final String rotation = mangaRotationChipValue(settings, seriesId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _SectionTitle('For this series'),
        const _FieldTitle('Reading mode'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-mode'),
          options: kMangaModeOptions,
          selected: mode,
          onSelect: (String value) => apply(
            () => setMangaSeriesOverride(
              settings,
              seriesId,
              'mode',
              value,
            ),
          ),
        ),
        const _FieldTitle('Rotation'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-rotation'),
          options: kReaderRotationOptions,
          selected: rotation,
          onSelect: (String value) => apply(
            () => setMangaSeriesOverride(
              settings,
              seriesId,
              'rotation',
              value,
            ),
          ),
        ),
        const _SectionTitle('Long strip'),
        const _FieldTitle('Tap zones'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-tap-zones'),
          options: kTapZoneOptions,
          selected: settings.getPref<String>(
            'reader.manga.tapZones',
            'Default',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.manga.tapZones', value),
          ),
        ),
        const _FieldTitle('Invert tap zones'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-invert-taps'),
          options: kInvertTapZoneOptions,
          selected: settings.getPref<String>(
            'reader.manga.invertTapZonesMode',
            'None',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString(
              'reader.manga.invertTapZonesMode',
              value,
            ),
          ),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-manga-side-padding'),
          label: 'Side padding',
          valueLabel:
              '${settings.getPref<double>('reader.manga.sidePadding', 3).round()}%',
          value: settings.getPref<double>('reader.manga.sidePadding', 3),
          min: 0,
          max: 40,
          divisions: 40,
          onChanged: (double value) => apply(
            () => settings.setPrefDouble('reader.manga.sidePadding', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-crop'),
          label: 'Crop borders',
          value: settings.getPref<bool>('reader.manga.cropBorders', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.cropBorders', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-smooth-auto-scroll'),
          label: 'Smooth Auto Scroll',
          value: settings.getPref<bool>(
            'reader.manga.smoothAutoScroll',
            true,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.smoothAutoScroll', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-animate-pages'),
          label: 'Animate page transitions',
          value: settings.getPref<bool>(
            'reader.manga.animatePageTransitions',
            true,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.animatePageTransitions',
              value,
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-split-wide'),
          label: 'Split wide pages',
          value: settings.getPref<bool>('reader.manga.splitWidePages', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.splitWidePages', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-rotate-wide'),
          label: 'Rotate wide pages to fit',
          value: settings.getPref<bool>('reader.manga.rotateWidePages', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.rotateWidePages', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-double-tap'),
          label: 'Double tap to zoom',
          value: settings.getPref<bool>('reader.manga.doubleTapZoom', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.doubleTapZoom', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-disable-zoom-out'),
          label: 'Disable zoom out',
          value: settings.getPref<bool>('reader.manga.disableZoomOut', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.disableZoomOut', value),
          ),
        ),
        const _SectionTitle('Long strip with gaps'),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-gap-crop'),
          label: 'Crop borders',
          value: settings.getPref<bool>(
            'reader.manga.longStripGapCropBorders',
            false,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.longStripGapCropBorders',
              value,
            ),
          ),
        ),
      ],
    );
  }

  Widget _general(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FieldTitle('Background color'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-background'),
          options: kBackgroundOptions,
          selected: settings.getPref<String>(
            'reader.manga.background',
            'Black',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.manga.background', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-page-overlay'),
          label: 'Show page number',
          value: settings.getPref<bool>(
            'reader.manga.pageNumberOverlay',
            true,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.pageNumberOverlay',
              value,
            ),
          ),
        ),
        const _FieldTitle('Use vertical chapter navigator in'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-manga-navigator'),
          options: const <({String value, String label})>[
            (value: 'Paged (left to right)', label: 'Paged (left to right)'),
            (value: 'Paged (right to left)', label: 'Paged (right to left)'),
            (value: 'Paged (vertical)', label: 'Paged (vertical)'),
            (value: 'Long strip', label: 'Long strip'),
            (value: 'Long strip with gaps', label: 'Long strip with gaps'),
          ],
          selected: settings.getPref<String>(
            'reader.manga.verticalNavigator',
            'Paged (left to right)',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString(
              'reader.manga.verticalNavigator',
              value,
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-fullscreen'),
          label: 'Fullscreen',
          value: settings.getPref<bool>('reader.manga.fullscreen', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.fullscreen', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-cutout'),
          label: 'Show content in cutout area',
          value: settings.getPref<bool>('reader.manga.cutoutArea', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.cutoutArea', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-keep-screen'),
          label: 'Keep screen on',
          value: settings.getPref<bool>('reader.manga.keepScreenOn', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.keepScreenOn', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-long-tap'),
          label: 'Show actions on long tap',
          value: settings.getPref<bool>(
            'reader.manga.actionsOnLongTap',
            true,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.actionsOnLongTap',
              value,
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-transition'),
          label: 'Always show chapter transition',
          value: settings.getPref<bool>(
            'reader.manga.alwaysShowChapterTransition',
            true,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.alwaysShowChapterTransition',
              value,
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-flash'),
          label: 'Flash on page change',
          value: settings.getPref<bool>(
            'reader.manga.flashOnPageChange',
            false,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool(
              'reader.manga.flashOnPageChange',
              value,
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-auto-webtoon'),
          label: 'Auto Webtoon Mode',
          value: settings.getPref<bool>('reader.manga.autoWebtoon', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.autoWebtoon', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-ai-enhance'),
          label: 'AI 4K image enhancer',
          value: settings.getPref<bool>('reader.manga.aiEnhance', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.aiEnhance', value),
          ),
        ),
        if (onTranslation != null)
          _CheckRow(
            key: const ValueKey<String>('reader-sheet-manga-translation'),
            label: 'Translation overlay',
            value: translationOn,
            onChanged: (bool value) {
              if (value != translationOn) onTranslation!();
            },
          ),
      ],
    );
  }

  Widget _customFilter(BuildContext context) {
    final bool customBrightness = settings.getPref<bool>(
      'reader.manga.customBrightness',
      false,
    );
    final bool customFilter = settings.getPref<bool>(
      'reader.manga.customColorFilter',
      false,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-custom-brightness'),
          label: 'Custom brightness',
          value: customBrightness,
          onChanged: (bool value) => apply(() {
            settings.setPrefBool('reader.manga.customBrightness', value);
            if (!value) {
              settings.setPrefDouble('reader.manga.brightness', 0);
            } else if (settings.getPref<double>(
                  'reader.manga.brightness',
                  0,
                ) <=
                0) {
              settings.setPrefDouble('reader.manga.brightness', 0.8);
            }
          }),
        ),
        if (customBrightness)
          _SliderTile(
            key: const ValueKey<String>('reader-sheet-manga-brightness'),
            label: 'Brightness',
            valueLabel:
                '${(settings.getPref<double>('reader.manga.brightness', 0) * 100).round()}%',
            value: settings.getPref<double>('reader.manga.brightness', 0),
            min: 0.1,
            max: 1,
            divisions: 9,
            onChanged: (double value) => apply(
              () => settings.setPrefDouble('reader.manga.brightness', value),
            ),
          ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-custom-filter'),
          label: 'Custom color filter',
          value: customFilter,
          onChanged: (bool value) => apply(() {
            settings.setPrefBool('reader.manga.customColorFilter', value);
            if (!value) {
              settings.setPrefString('reader.manga.colourFilter', 'None');
            } else if (settings.getPref<String>(
                  'reader.manga.colourFilter',
                  'None',
                ) ==
                'None') {
              settings.setPrefString('reader.manga.colourFilter', 'Grayscale');
            }
          }),
        ),
        if (customFilter)
          _ChoiceWrap(
            key: const ValueKey<String>('reader-sheet-manga-filter'),
            options: kColourFilterOptions,
            selected: settings.getPref<String>(
              'reader.manga.colourFilter',
              'None',
            ),
            onSelect: (String value) => apply(
              () => settings.setPrefString('reader.manga.colourFilter', value),
            ),
          ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-grayscale'),
          label: 'Grayscale',
          value: settings.getPref<bool>('reader.manga.customGrayscale', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.customGrayscale', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-manga-inverted'),
          label: 'Inverted',
          value: settings.getPref<bool>('reader.manga.customInverted', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.manga.customInverted', value),
          ),
        ),
      ],
    );
  }
}

class _NovelTabContent extends StatelessWidget {
  const _NovelTabContent({
    required this.tab,
    required this.settings,
    required this.apply,
  });

  final ReaderSettingsTab tab;
  final AppSettingsController settings;
  final void Function(VoidCallback) apply;

  @override
  Widget build(BuildContext context) {
    return switch (tab) {
      ReaderSettingsTab.readingMode => _readingMode(context),
      ReaderSettingsTab.general => _general(context),
      ReaderSettingsTab.customFilter => _customFilter(context),
    };
  }

  Widget _readingMode(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _SectionTitle('For this book'),
        const _FieldTitle('Reading mode'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-mode'),
          options: const <({String value, String label})>[
            (value: 'Scroll', label: 'Scroll'),
            (value: 'Paged', label: 'Paged'),
          ],
          selected: settings.getPref<String>(
            'reader.novel.scrollMode',
            'Scroll',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.novel.scrollMode', value),
          ),
        ),
        const _FieldTitle('Rotation'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-rotation'),
          options: kReaderRotationOptions,
          selected: settings.getPref<String>(
            'reader.novel.orientation',
            'Portrait',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.novel.orientation', value),
          ),
        ),
        const _SectionTitle('Text'),
        const _FieldTitle('Font family'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-font'),
          options: const <({String value, String label})>[
            (value: 'System', label: 'System'),
            (value: 'Inter', label: 'Inter'),
            (value: 'Serif', label: 'Serif'),
            (value: 'Nunito', label: 'Nunito'),
            (value: 'Noto Sans', label: 'Noto Sans'),
          ],
          selected: settings.getPref<String>('reader.novel.font', 'System'),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.novel.font', value),
          ),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-novel-font-size'),
          label: 'Font size',
          valueLabel: '${settings.novelFontSize.round()} sp',
          value: settings.novelFontSize.clamp(12, 24),
          min: 12,
          max: 24,
          divisions: 12,
          onChanged: (double value) =>
              apply(() => settings.setNovelFontSize(value)),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-novel-line-height'),
          label: 'Line height',
          valueLabel: settings.novelLineHeight.toStringAsFixed(1),
          value: settings.novelLineHeight.clamp(1.2, 2.2),
          min: 1.2,
          max: 2.2,
          divisions: 10,
          onChanged: (double value) =>
              apply(() => settings.setNovelLineHeight(value)),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-novel-paragraph'),
          label: 'Paragraph spacing',
          valueLabel:
              '${settings.getPref<double>('reader.novel.paragraphSpacing', 0.8).toStringAsFixed(1)} em',
          value: settings.getPref<double>('reader.novel.paragraphSpacing', 0.8),
          min: 0,
          max: 2,
          divisions: 10,
          onChanged: (double value) => apply(
            () => settings.setPrefDouble(
              'reader.novel.paragraphSpacing',
              value,
            ),
          ),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-novel-margins'),
          label: 'Margins',
          valueLabel:
              '${settings.getPref<double>('reader.novel.margins', 28).round()} dp',
          value: settings.getPref<double>('reader.novel.margins', 28),
          min: 0,
          max: 48,
          divisions: 12,
          onChanged: (double value) => apply(
            () => settings.setPrefDouble('reader.novel.margins', value),
          ),
        ),
        const _FieldTitle('Alignment'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-alignment'),
          options: const <({String value, String label})>[
            (value: 'Left', label: 'Left'),
            (value: 'Justify', label: 'Justify'),
          ],
          selected: settings.getPref<String>(
            'reader.novel.alignment',
            'Left',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.novel.alignment', value),
          ),
        ),
        const _FieldTitle('Text direction'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-direction'),
          options: const <({String value, String label})>[
            (value: 'Auto', label: 'Auto'),
            (value: 'Left to right', label: 'LTR'),
            (value: 'Right to left', label: 'RTL'),
          ],
          selected: settings.getPref<String>(
            'reader.novel.textDirection',
            'Auto',
          ),
          onSelect: (String value) => apply(
            () => settings.setPrefString('reader.novel.textDirection', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-indent'),
          label: 'First-line indent',
          value: settings.getPref<bool>(
            'reader.novel.firstLineIndent',
            false,
          ),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.firstLineIndent', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-bold'),
          label: 'Bold text',
          value: settings.getPref<bool>('reader.novel.bold', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.bold', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-page-turn'),
          label: 'Paper page turn',
          value: settings.getPref<bool>('reader.novel.pageTurn', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.pageTurn', value),
          ),
        ),
      ],
    );
  }

  Widget _general(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FieldTitle('Reader theme'),
        _ChoiceWrap(
          key: const ValueKey<String>('reader-sheet-novel-theme'),
          options: <({String value, String label})>[
            for (final ReaderTheme theme in ReaderTheme.values)
              (value: theme.name, label: readerThemeLabel(theme)),
          ],
          selected: settings.novelTheme.name,
          onSelect: (String value) => apply(
            () => settings.setNovelTheme(
              ReaderTheme.values.firstWhere(
                (ReaderTheme theme) => theme.name == value,
              ),
            ),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-fullscreen'),
          label: 'Fullscreen',
          value: settings.getPref<bool>('reader.novel.fullscreen', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.fullscreen', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-cutout'),
          label: 'Show content in cutout area',
          value: settings.getPref<bool>('reader.novel.cutoutArea', true),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.cutoutArea', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-keep-screen'),
          label: 'Keep screen on',
          value: settings.getPref<bool>('reader.novel.keepScreenOn', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.keepScreenOn', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-volume-keys'),
          label: 'Volume keys turn chapters',
          value: settings.getPref<bool>('reader.novel.volumeKeys', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.volumeKeys', value),
          ),
        ),
        _SliderTile(
          key: const ValueKey<String>('reader-sheet-novel-auto-scroll'),
          label: 'Auto-scroll speed',
          valueLabel:
              settings.getPref<double>('reader.novel.autoScrollSpeed', 0) <= 0
                  ? 'Off'
                  : settings
                      .getPref<double>('reader.novel.autoScrollSpeed', 0)
                      .round()
                      .toString(),
          value: settings.getPref<double>('reader.novel.autoScrollSpeed', 0),
          min: 0,
          max: 10,
          divisions: 10,
          onChanged: (double value) => apply(
            () => settings.setPrefDouble('reader.novel.autoScrollSpeed', value),
          ),
        ),
      ],
    );
  }

  Widget _customFilter(BuildContext context) {
    final bool customBrightness = settings.getPref<bool>(
      'reader.novel.customBrightness',
      false,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-custom-brightness'),
          label: 'Custom brightness',
          value: customBrightness,
          onChanged: (bool value) => apply(() {
            settings.setPrefBool('reader.novel.customBrightness', value);
            if (!value) {
              settings.setPrefDouble('reader.novel.brightness', 0);
            } else if (settings.getPref<double>(
                  'reader.novel.brightness',
                  0,
                ) <=
                0) {
              settings.setPrefDouble('reader.novel.brightness', 0.8);
            }
          }),
        ),
        if (customBrightness)
          _SliderTile(
            key: const ValueKey<String>('reader-sheet-novel-brightness'),
            label: 'Brightness',
            valueLabel:
                '${(settings.getPref<double>('reader.novel.brightness', 0) * 100).round()}%',
            value: settings.getPref<double>('reader.novel.brightness', 0),
            min: 0.1,
            max: 1,
            divisions: 9,
            onChanged: (double value) => apply(
              () => settings.setPrefDouble('reader.novel.brightness', value),
            ),
          ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-grayscale'),
          label: 'Grayscale',
          value: settings.getPref<bool>('reader.novel.customGrayscale', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.customGrayscale', value),
          ),
        ),
        _CheckRow(
          key: const ValueKey<String>('reader-sheet-novel-inverted'),
          label: 'Inverted',
          value: settings.getPref<bool>('reader.novel.customInverted', false),
          onChanged: (bool value) => apply(
            () => settings.setPrefBool('reader.novel.customInverted', value),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        label,
        style: AppText.body.copyWith(
          color: _kSheetText,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FieldTitle extends StatelessWidget {
  const _FieldTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(
        label,
        style: AppText.body.copyWith(
          color: _kSheetText,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ChoiceWrap extends StatelessWidget {
  const _ChoiceWrap({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<({String value, String label})> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final ({String value, String label}) option in options)
          _ChoiceChip(
            key: ValueKey<String>(
              'reader-sheet-choice-${option.value.toLowerCase().replaceAll(' ', '-')}',
            ),
            label: option.label,
            selected: option.value == selected,
            onTap: () => onSelect(option.value),
          ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? AppColors.accent : _kChipBorder,
            ),
          ),
          child: Text(
            label,
            style: AppText.body.copyWith(
              color: selected ? Colors.white : _kSheetText,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: value ? AppColors.accent : _kSheetMuted,
                  width: 1.6,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: AppText.body.copyWith(
                  color: _kSheetText,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(
                    color: _kSheetText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _kTrack,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  valueLabel,
                  style: AppText.caption.copyWith(
                    color: _kSheetText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.accent,
              inactiveTrackColor: _kTrack,
              thumbColor: Colors.white,
              overlayColor: AppColors.accent.withValues(alpha: 0.18),
              trackHeight: 6,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
