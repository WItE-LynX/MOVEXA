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
    return HomeFeed(
      mode: mode,
      heroes: titles.take(5).toList(growable: false),
      watchList: _watchList(titles),
      rows: <HomeRow>[
        for (int index = 0; index < rails.length; index++)
          HomeRow(
            id: rails[index].id,
            title: rails[index].title,
            items: _itemsFor(rails[index].id, titles, index),
          ),
      ],
    );
  }

  List<HomeRowItem> _itemsFor(
    String id,
    List<MediaTitle> titles,
    int index,
  ) {
    List<MediaTitle> selected;
    switch (id) {
      case 'topRated':
      case 'allTime':
        selected = List<MediaTitle>.of(titles)
          ..sort((MediaTitle a, MediaTitle b) => b.rating.compareTo(a.rating));
        break;
      case 'newReleases':
      case 'newEpisodes':
        selected = List<MediaTitle>.of(titles)
          ..sort((MediaTitle a, MediaTitle b) {
            final DateTime? left = a.releaseDateTime;
            final DateTime? right = b.releaseDateTime;
            if (left != null && right != null) return right.compareTo(left);
            return b.year.compareTo(a.year);
          });
        break;
      case 'coming':
      case 'nextSeason':
        selected = List<MediaTitle>.of(titles)
          ..sort((MediaTitle a, MediaTitle b) {
            final DateTime? left = a.releaseDateTime;
            final DateTime? right = b.releaseDateTime;
            if (left != null && right != null) return left.compareTo(right);
            return a.year.compareTo(b.year);
          });
        break;
      case 'topMovies':
      case 'animeMovies':
        selected = titles
            .where((MediaTitle title) => title.episodes == 1)
            .toList(growable: false);
        break;
      case 'topSeries':
        selected = titles
            .where((MediaTitle title) => title.episodes > 1)
            .toList(growable: false);
        break;
      case 'action':
        selected = titles
            .where(
              (MediaTitle title) => title.genres.any(
                (String genre) =>
                    genre == 'Action' ||
                    genre == 'Adventure' ||
                    genre == 'Thriller',
              ),
            )
            .toList(growable: false);
        break;
      case 'fantasy':
        selected = titles
            .where(
              (MediaTitle title) => title.genres.contains('Fantasy'),
            )
            .toList(growable: false);
        break;
      case 'completed':
        selected = titles
            .where((MediaTitle title) => title.status == 'Completed')
            .toList(growable: false);
        break;
      case 'airing':
        selected = titles
            .where(
              (MediaTitle title) =>
                  title.status == 'Airing' || title.status == 'Ongoing',
            )
            .toList(growable: false);
        break;
      case 'latestChapters':
        selected = List<MediaTitle>.of(titles).reversed.toList(growable: false);
        break;
      default:
        selected = titles;
    }
    if (selected.isEmpty) selected = titles;
    // CR-40 needs enough real titles behind each segment chip. Keeping a
    // larger lazy list costs nothing on screen; every chip can then swap in
    // six or more local titles instead of running dry.
    const int railTarget = 30;
    if (selected.length <= railTarget) {
      return <HomeRowItem>[
        for (final MediaTitle title in selected) HomeRowItem(title),
      ];
    }
    return _cycle(selected, index, count: railTarget);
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

  List<HomeRowItem> _cycle(
    List<MediaTitle> titles,
    int offset, {
    int count = 6,
  }) {
    return List<HomeRowItem>.generate(
      count,
      (int index) => HomeRowItem(
        titles[(offset + index) % titles.length],
      ),
    );
  }
}
