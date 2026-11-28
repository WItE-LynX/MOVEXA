import '../../../core/content/content_type.dart';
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

  Future<HomeFeed> load(ContentMode mode) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    switch (scenario) {
      case HomeScenario.success:
        return _feedFor(mode);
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

  HomeFeed _feedFor(ContentMode mode) {
    final List<MediaTitle> titles = MockCatalogue.forType(mode);
    return HomeFeed(
      mode: mode,
      heroes: titles.take(5).toList(growable: false),
      watchList: <HomeRowItem>[
        HomeRowItem(titles[3], progress: 0.35),
        HomeRowItem(titles[4], progress: 0.72),
        HomeRowItem(titles[5], progress: 0.15),
      ],
      rows: <HomeRow>[
        HomeRow(
          id: 'continue',
          title: mode.continueLabel,
          items: <HomeRowItem>[
            HomeRowItem(titles[0], progress: 0.62),
            HomeRowItem(titles[1], progress: 0.28),
            HomeRowItem(titles[2], progress: 0.84),
          ],
        ),
        HomeRow(
          id: 'recent',
          title: 'Recently released',
          items: _cycle(titles, 3),
        ),
        HomeRow(
          id: 'trending',
          title: 'Trending',
          items: _cycle(titles, 1),
        ),
        HomeRow(
          id: 'popular',
          title: 'Popular This Week',
          items: _cycle(titles, 2),
        ),
        HomeRow(
          id: 'topRated',
          title: 'Top Rated',
          items: _topRated(titles),
        ),
      ],
    );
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
