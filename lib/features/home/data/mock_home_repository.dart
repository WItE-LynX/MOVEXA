import '../../../core/content/rail_catalogue.dart';
import '../../catalogue/data/mock_catalogue.dart';
import '../models/home_models.dart';

enum HomeScenario { success, empty, failure }

/// Local-only Home data source.
///
/// No HTTP client, no service call and no real title is used. The repository is
/// injectable so loading, empty and failure states can be exercised in tests.
class MockHomeRepository {
  const MockHomeRepository({
    this.scenario = HomeScenario.success,
    this.delay = const Duration(milliseconds: 500),
  });

  final HomeScenario scenario;
  final Duration delay;

  Future<HomeFeed> load(ContentMode mode, {bool kidsMode = false}) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    switch (scenario) {
      case HomeScenario.success:
        return _feedFor(mode, kidsMode: kidsMode);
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

  HomeFeed _feedFor(ContentMode mode, {required bool kidsMode}) {
    final List<MediaTitle> titles =
        MockCatalogue.forType(mode, kidsMode: kidsMode);
    if (titles.isEmpty) {
      return HomeFeed(
        mode: mode,
        heroes: const <MediaTitle>[],
        rows: const <HomeRow>[],
      );
    }
    final List<RailDefinition> rails = homeRailsFor(mode);
    final int continueCount = titles.length < 3 ? titles.length : 3;
    return HomeFeed(
      mode: mode,
      heroes: titles.take(5).toList(growable: false),
      watchList: _watchList(titles),
      rows: <HomeRow>[
        for (int index = 0; index < rails.length; index++)
          HomeRow(
            id: rails[index].id,
            title: rails[index].title,
            items: rails[index].id == 'continue'
                ? <HomeRowItem>[
                    for (int item = 0; item < continueCount; item++)
                      HomeRowItem(
                        titles[item],
                        progress: <double>[0.62, 0.28, 0.84][item],
                      ),
                  ]
                : rails[index].id == 'topRated'
                    ? _topRated(titles)
                    : _cycle(titles, index),
          ),
      ],
    );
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

  List<HomeRowItem> _cycle(List<MediaTitle> titles, int offset) {
    return List<HomeRowItem>.generate(
      6,
      (int index) => HomeRowItem(
        titles[(offset + index) % titles.length],
      ),
    );
  }

  List<HomeRowItem> _topRated(List<MediaTitle> titles) {
    final List<MediaTitle> sorted = List<MediaTitle>.of(titles)
      ..sort((MediaTitle a, MediaTitle b) => b.rating.compareTo(a.rating));
    return sorted
        .take(6)
        .map((MediaTitle title) => HomeRowItem(title))
        .toList(growable: false);
  }
}
