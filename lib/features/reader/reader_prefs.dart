// Reader preference vocabulary shared by the manga reader and its settings
// sheet. The labels and values mirror TachiyomiSY so the in-reader sheet reads
// like the reference screenshots, while the keys stay MOVEXA-local.
//
// "Default" is never stored for a series. It means "use the global reader
// preference", which is what the TachiyomiSY sheet calls Default as well.

import '../../core/settings/app_settings.dart';

/// The five reading modes TachiyomiSY exposes.
enum ReaderReadingMode {
  pagedLeftToRight,
  pagedRightToLeft,
  pagedVertical,
  longStrip,
  longStripGaps,
}

const List<({String value, String label})> kMangaModeOptions =
    <({String value, String label})>[
  (value: 'default', label: 'Default'),
  (value: 'pagedLtr', label: 'Paged (left to right)'),
  (value: 'pagedRtl', label: 'Paged (right to left)'),
  (value: 'pagedVertical', label: 'Paged (vertical)'),
  (value: 'longStrip', label: 'Long strip'),
  (value: 'longStripGaps', label: 'Long strip with gaps'),
];

const List<({String value, String label})> kReaderRotationOptions =
    <({String value, String label})>[
  (value: 'Default', label: 'Default'),
  (value: 'Free', label: 'Free'),
  (value: 'Portrait', label: 'Portrait'),
  (value: 'Landscape', label: 'Landscape'),
  (value: 'Locked portrait', label: 'Locked portrait'),
  (value: 'Locked landscape', label: 'Locked landscape'),
  (value: 'Reverse portrait', label: 'Reverse portrait'),
];

const List<({String value, String label})> kTapZoneOptions =
    <({String value, String label})>[
  (value: 'Default', label: 'Default'),
  (value: 'L shaped', label: 'L shaped'),
  (value: 'Kindle-ish', label: 'Kindle-ish'),
  (value: 'Edge', label: 'Edge'),
  (value: 'Right and Left', label: 'Right and Left'),
  (value: 'Disabled', label: 'Disabled'),
];

const List<({String value, String label})> kInvertTapZoneOptions =
    <({String value, String label})>[
  (value: 'None', label: 'None'),
  (value: 'Horizontal', label: 'Horizontal'),
  (value: 'Vertical', label: 'Vertical'),
  (value: 'Both', label: 'Both'),
];

const List<({String value, String label})> kBackgroundOptions =
    <({String value, String label})>[
  (value: 'Black', label: 'Black'),
  (value: 'Gray', label: 'Gray'),
  (value: 'White', label: 'White'),
  (value: 'Auto', label: 'Auto'),
];

const List<({String value, String label})> kColourFilterOptions =
    <({String value, String label})>[
  (value: 'None', label: 'None'),
  (value: 'Grayscale', label: 'Grayscale'),
  (value: 'Sepia', label: 'Sepia'),
  (value: 'Invert', label: 'Inverted'),
];

String mangaModeValueForDirection(MangaDirection direction) {
  return switch (direction) {
    MangaDirection.leftToRight => 'pagedLtr',
    MangaDirection.rightToLeft => 'pagedRtl',
    MangaDirection.vertical => 'pagedVertical',
    MangaDirection.longStrip => 'longStrip',
    MangaDirection.longStripGaps => 'longStripGaps',
  };
}

MangaDirection directionForMangaMode(MangaDirection current, String value) {
  return switch (value) {
    'pagedLtr' => MangaDirection.leftToRight,
    'pagedRtl' => MangaDirection.rightToLeft,
    'pagedVertical' => MangaDirection.vertical,
    'longStrip' => MangaDirection.longStrip,
    'longStripGaps' => MangaDirection.longStripGaps,
    _ => current,
  };
}

String mangaModeLabel(String value) {
  for (final ({String value, String label}) option in kMangaModeOptions) {
    if (option.value == value) return option.label;
  }
  return kMangaModeOptions.first.label;
}

String _seriesKey(String seriesId, String name) =>
    'reader.manga.series.$seriesId.$name';

/// The stored series override, or [defaultValue] when the reader is running
/// from the global preference.
String mangaSeriesOverride(
  AppSettingsController settings,
  String seriesId,
  String name, [
  String defaultValue = 'Default',
]) {
  if (seriesId.isEmpty) return defaultValue;
  return settings.getPref<String>(_seriesKey(seriesId, name), defaultValue);
}

void setMangaSeriesOverride(
  AppSettingsController settings,
  String seriesId,
  String name,
  String value,
) {
  if (seriesId.isEmpty) return;
  settings.setPrefString(_seriesKey(seriesId, name), value);
}

/// The mode the manga reader should render for [seriesId].
ReaderReadingMode mangaModeFor(
  AppSettingsController settings,
  String seriesId,
) {
  final String override = mangaSeriesOverride(settings, seriesId, 'mode');
  final String value = override == 'Default'
      ? mangaModeValueForDirection(settings.mangaDirection)
      : override;
  return switch (value) {
    'pagedLtr' => ReaderReadingMode.pagedLeftToRight,
    'pagedRtl' => ReaderReadingMode.pagedRightToLeft,
    'pagedVertical' => ReaderReadingMode.pagedVertical,
    'longStrip' => ReaderReadingMode.longStrip,
    _ => ReaderReadingMode.longStripGaps,
  };
}

/// The label used by the reading-mode chips, including Default.
String mangaModeChipValue(
  AppSettingsController settings,
  String seriesId,
) {
  return mangaSeriesOverride(settings, seriesId, 'mode');
}

/// The rotation the manga reader should use for [seriesId].
String mangaRotationFor(
  AppSettingsController settings,
  String seriesId,
) {
  final String override = mangaSeriesOverride(
    settings,
    seriesId,
    'rotation',
  );
  if (override != 'Default') return override;
  return settings.getPref<String>('reader.manga.orientation', 'Portrait');
}

/// The label used by the rotation chips, including Default.
String mangaRotationChipValue(
  AppSettingsController settings,
  String seriesId,
) {
  return mangaSeriesOverride(
    settings,
    seriesId,
    'rotation',
  );
}

String novelRotationFor(AppSettingsController settings) {
  return settings.getPref<String>('reader.novel.orientation', 'Portrait');
}
