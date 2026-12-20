import '../../../core/content/content_type.dart';
import '../../../core/content/rail_catalogue.dart';
import '../../catalogue/data/mock_catalogue.dart';
import '../models/home_models.dart';
import 'now_playing_repository.dart';

enum HomeScenario { success, empty, failure }

/// Local-only Home data source.
///
/// No HTTP client, no service call and no real title is used. The repository is
/// injectable so loading, empty and failure states can be exercised in tests.
class MockHomeRepository {
  const MockHomeRepository({
    this.scenario = HomeScenario.success,
    // Local sample data is built in memory; no artificial wait before Home
    // paints it. Tests that exercise the loading state pass an explicit delay.
    this.delay = Duration.zero,
  });

  final HomeScenario scenario;
  final Duration delay;

  Future<HomeFeed> load(
    ContentMode mode, {
    bool kidsMode = false,
    bool adultMode = false,
  }) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    switch (scenario) {
      case HomeScenario.success:
        return _feedFor(mode, kidsMode: kidsMode, adultMode: adultMode);
      case HomeScenario.empty:
        return HomeFeed(
          mode: mode,
          heroes: const <MediaTitle>[],
          rows: const <HomeRow>[],
        );
      case HomeScenario.failure:
        throw StateError('The local mock Home feed failed on purpose.');
    }
  }

  HomeFeed _feedFor(
    ContentMode mode, {
    required bool kidsMode,
    required bool adultMode,
  }) {
    final List<MediaTitle> titles = MockCatalogue.forType(
      mode,
      kidsMode: kidsMode,
      adultMode: adultMode,
    );
    if (titles.isEmpty) {
      return HomeFeed(
        mode: mode,
        heroes: const <MediaTitle>[],
        rows: const <HomeRow>[],
      );
    }
    final DateTime now = DateTime.now();
    final List<RailDefinition> rails = homeRailsFor(mode);
    return HomeFeed(
      mode: mode,
      heroes: titles.take(5).toList(growable: false),
      watchList: _watchList(titles),
      rows: <HomeRow>[
        for (final RailDefinition rail in rails)
          HomeRow(
            id: rail.id,
            title: rail.title,
            items: _itemsFor(mode, rail, titles, now),
          ),
      ],
    );
  }

  List<HomeRowItem> _itemsFor(
    ContentType type,
    RailDefinition rail,
    List<MediaTitle> titles,
    DateTime now,
  ) {
    final List<MediaTitle> selected = rail.id == 'nowPlaying'
        ? NowPlayingRepository.instance.order(titles)
        : railTitlesFor(type, rail.id, titles, now: now);
    return <HomeRowItem>[
      for (final MediaTitle title in selected) HomeRowItem(title),
    ];
  }

  List<HomeRowItem> _watchList(List<MediaTitle> titles) {
    const List<double> progress = <double>[0.35, 0.72, 0.15];
    final int count = titles.length < 3 ? titles.length : 3;
    return <HomeRowItem>[
      for (int index = 0; index < count; index++)
        HomeRowItem(
          titles[(index + 3) % titles.length],
          progress: progress[index],
        ),
    ];
  }
}
