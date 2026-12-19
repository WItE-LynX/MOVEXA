import '../../../core/content/content_type.dart';
import '../../../core/library/library_models.dart';
import '../../../core/settings/app_settings.dart';
import 'mock_catalogue.dart';

/// Local-only Phase 3 fixtures used by tests and explicit fixture seeding.
///
/// Every value is fictional. No third-party title, poster, person or metadata
/// is copied, and nothing is fetched from a network. Production screens never
/// call [ensureSeeded]; only tests and developer fixtures opt in.
class MockLibrary {
  MockLibrary._();

  /// The eight library rows and four history rows from the old automatic demo
  /// seed. Upgrade cleanup removes only these ids once, leaving anything the
  /// viewer saved from providers or sources untouched.
  static const List<String> legacySeedTitleIds = <String>[
    'astra-vale',
    'neon-koi',
    'last-cartographer',
    'midnight-transit',
    'ink-and-iron',
    'lantern-keep',
    'ashes-of-aether',
    'ninth-door',
  ];

  static void purgeLegacyDemoSeed(AppSettingsController settings) {
    if (settings.legacyDemoCleanupDone) return;
    settings.purgeLibraryEntries(legacySeedTitleIds);
    settings.markLegacyDemoCleanupDone();
  }

  static void ensureSeeded(AppSettingsController settings) {
    settings.seedLibraryIfNeeded(
      entries: <LibraryEntry>[
        _entry('astra-vale', ContentType.anime, LibraryStatus.watching, 6),
        _entry('neon-koi', ContentType.anime, LibraryStatus.planned, 4),
        _entry(
          'last-cartographer',
          ContentType.movieTv,
          LibraryStatus.completed,
          12,
        ),
        _entry(
          'midnight-transit',
          ContentType.movieTv,
          LibraryStatus.watching,
          3,
        ),
        _entry('ink-and-iron', ContentType.manga, LibraryStatus.watching, 2),
        _entry('lantern-keep', ContentType.manga, LibraryStatus.planned, 5),
        _entry(
          'ashes-of-aether',
          ContentType.novel,
          LibraryStatus.completed,
          9,
        ),
        _entry('ninth-door', ContentType.novel, LibraryStatus.onHold, 8),
      ],
      history: <HistoryEntry>[
        HistoryEntry(
          titleId: 'astra-vale',
          contentType: ContentType.anime,
          unit: 'Episode 4',
          progress: 0.42,
          viewedAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        HistoryEntry(
          titleId: 'midnight-transit',
          contentType: ContentType.movieTv,
          unit: 'Episode 2',
          progress: 0.68,
          viewedAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
        HistoryEntry(
          titleId: 'ink-and-iron',
          contentType: ContentType.manga,
          unit: 'Chapter 7',
          progress: 0.5,
          viewedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        HistoryEntry(
          titleId: 'ashes-of-aether',
          contentType: ContentType.novel,
          unit: 'Chapter 3',
          progress: 0.24,
          viewedAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ],
    );
  }

  static LibraryEntry _entry(
    String id,
    ContentType type,
    LibraryStatus status,
    int daysAgo,
  ) {
    return LibraryEntry(
      titleId: id,
      contentType: type,
      status: status,
      addedAt: DateTime.now().subtract(Duration(days: daysAgo)),
    );
  }

  static List<CatalogueEntry> entriesFor(
    ContentType type, {
    bool kidsMode = false,
    bool adultMode = false,
  }) {
    return MockCatalogue.forType(
      type,
      kidsMode: kidsMode,
      adultMode: adultMode,
    )
        .map(
          (title) => CatalogueEntry(contentType: type, title: title),
        )
        .toList(growable: false);
  }

  /// Next release rows for Anime and Movies & Series, keyed to today so the
  /// local calendar always has a populated day.
  static List<MockRelease> releases() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    return <MockRelease>[
      MockRelease(
        day: today,
        time: '18:00',
        id: 'astra-vale',
        label: 'Episode 6',
        delayed: false,
      ),
      MockRelease(
        day: today,
        time: '21:00',
        id: 'midnight-transit',
        label: 'Episode 3',
        delayed: false,
      ),
      MockRelease(
        day: today.add(const Duration(days: 1)),
        time: '12:30',
        id: 'neon-koi',
        label: 'Episode 2',
        delayed: false,
      ),
      MockRelease(
        day: today.add(const Duration(days: 1)),
        time: '20:00',
        id: 'salt-and-starlight',
        label: 'Episode 5',
        delayed: false,
      ),
      MockRelease(
        day: today.add(const Duration(days: 2)),
        time: '19:00',
        id: 'hollow-season',
        label: 'Episode 4',
        delayed: true,
      ),
      MockRelease(
        day: today.add(const Duration(days: 4)),
        time: '10:00',
        id: 'last-cartographer',
        label: 'Restored edition',
        delayed: false,
      ),
      MockRelease(
        day: today.subtract(const Duration(days: 1)),
        time: '22:00',
        id: 'quiet-engine',
        label: 'Streaming premiere',
        delayed: false,
      ),
    ];
  }

  static const List<MockPerson> people = <MockPerson>[
    MockPerson(
      id: 'mira-sol',
      name: 'Mira Sol',
      role: 'Voice · Astra Vale',
      bio: 'Fictional voice actor in the MOVEXA demo catalogue. Credits are '
          'local fixture text and do not describe a real person.',
      relatedIds: <String>['astra-vale', 'neon-koi'],
    ),
    MockPerson(
      id: 'kenji-arata',
      name: 'Kenji Arata',
      role: 'Director · Midnight Transit',
      bio: 'Fictional director created for the local demo. No real production '
          'credit is implied.',
      relatedIds: <String>['midnight-transit', 'quiet-engine'],
    ),
    MockPerson(
      id: 'iris-vale',
      name: 'Iris Vale',
      role: 'Author · Ashes of Aether',
      bio:
          'Fictional author in the MOVEXA demo library. The name and works are '
          'original to this prototype.',
      relatedIds: <String>['ashes-of-aether', 'ninth-door'],
    ),
    MockPerson(
      id: 'toma-reed',
      name: 'Toma Reed',
      role: 'Illustrator · Ink & Iron',
      bio: 'Fictional illustrator for the demo manga shelf. No third-party '
          'artwork is bundled.',
      relatedIds: <String>['ink-and-iron', 'paper-dragons'],
    ),
  ];

  static MockPerson? personFor(String id) {
    for (final MockPerson person in people) {
      if (person.id == id) return person;
    }
    return null;
  }

  static const List<MockDownload> downloads = <MockDownload>[
    MockDownload(
      id: 'astra-vale',
      label: 'Episode 4',
      detail: 'Video · 24 min',
      progress: 0.42,
      state: DownloadState.downloading,
      size: '182 MB',
      type: ContentType.anime,
    ),
    MockDownload(
      id: 'midnight-transit',
      label: 'Episode 2',
      detail: 'Video · 48 min',
      progress: 1,
      state: DownloadState.complete,
      size: '1.1 GB',
      type: ContentType.movieTv,
    ),
    MockDownload(
      id: 'ink-and-iron',
      label: 'Chapter 7',
      detail: 'Manga · 18 pages',
      progress: 0.6,
      state: DownloadState.paused,
      size: '64 MB',
      type: ContentType.manga,
    ),
    MockDownload(
      id: 'lantern-keep',
      label: 'Chapter 2',
      detail: 'Manga · 22 pages',
      progress: 0.18,
      state: DownloadState.failed,
      size: '12 MB',
      type: ContentType.manga,
    ),
    MockDownload(
      id: 'ashes-of-aether',
      label: 'Chapter 3',
      detail: 'Novel · 4,200 words',
      progress: 1,
      state: DownloadState.complete,
      size: '2 MB',
      type: ContentType.novel,
    ),
  ];
}

class MockRelease {
  const MockRelease({
    required this.day,
    required this.time,
    required this.id,
    required this.label,
    required this.delayed,
  });

  final DateTime day;
  final String time;
  final String id;
  final String label;
  final bool delayed;

  CatalogueEntry? get entry => MockCatalogue.entryFor(id);
}

class MockPerson {
  const MockPerson({
    required this.id,
    required this.name,
    required this.role,
    required this.bio,
    required this.relatedIds,
  });

  final String id;
  final String name;
  final String role;
  final String bio;
  final List<String> relatedIds;

  List<CatalogueEntry> get related {
    return <CatalogueEntry>[
      for (final String id in relatedIds)
        if (MockCatalogue.entryFor(id) case final CatalogueEntry entry) entry,
    ];
  }
}

enum DownloadState { downloading, paused, complete, failed }

class MockDownload {
  const MockDownload({
    required this.id,
    required this.label,
    required this.detail,
    required this.progress,
    required this.state,
    required this.size,
    required this.type,
  });

  final String id;
  final String label;
  final String detail;
  final double progress;
  final DownloadState state;
  final String size;
  final ContentType type;

  CatalogueEntry? get entry => MockCatalogue.entryFor(id);

  String get stateLabel {
    switch (state) {
      case DownloadState.downloading:
        return 'Downloading';
      case DownloadState.paused:
        return 'Paused';
      case DownloadState.complete:
        return 'Downloaded';
      case DownloadState.failed:
        return 'Failed';
    }
  }
}

/// Local sample pages for the manga reader. Each page is an original gradient
/// composition drawn from theme tokens, never a copied panel.
class MockReader {
  MockReader._();

  static const int mangaPageCount = 10;

  static const List<String> chapterTitles = <String>[
    'Chapter 1 · The first route',
    'Chapter 2 · A map that moves',
    'Chapter 3 · The lantern hour',
    'Chapter 4 · Paper and iron',
  ];

  static const List<String> chapterDates = <String>[
    'Dec 8, 2026',
    'Dec 1, 2026',
    'Nov 24, 2026',
    'Nov 17, 2026',
  ];

  static const List<String> novelParagraphs = <String>[
    'The train left the coast before the light had decided what colour to be. '
        'Mara watched the last houses thin into marsh grass and told herself '
        'she was not afraid of arriving.',
    'In her bag, the letter had already softened at the folds. It said only '
        'that the archive had reopened, and that the door she remembered was '
        'no longer where she had left it.',
    'She had spent nine years learning the shape of that sentence without '
        'ever saying it aloud. Now the carriage hummed, the windows held their '
        'grey reflections, and the sentence sat beside her like a passenger.',
    'At the third stop a woman in a copper coat boarded and chose the seat '
        'opposite. She did not speak until the fields had become a tunnel, and '
        'then she asked whether Mara was going to the archive.',
    'Mara said yes. The woman nodded as if this were the only answer she had '
        'come for, and the tunnel folded the world into a narrow line of '
        'lamplight.',
    'Somewhere below the floor, the wheels counted the distance in a language '
        'older than maps. Mara closed her eyes and let the count carry her.',
  ];

  static String mangaPageLabel(int page) {
    return 'Page ${page + 1}';
  }
}
