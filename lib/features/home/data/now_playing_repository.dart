import '../models/home_models.dart';

/// A4-D03: the Now Playing row needs backend usage statistics in Batch B.
/// This interface keeps the screen honest: the UI only sees ordered titles and
/// the sample implementation is clearly labelled in the rail subtitle.
abstract class NowPlayingOrdering {
  List<MediaTitle> order(Iterable<MediaTitle> titles);
}

/// Deterministic local sample order: rating first, then newest release.
///
/// It is stable across launches and never claims to be live analytics.
class SampleNowPlayingOrdering implements NowPlayingOrdering {
  const SampleNowPlayingOrdering();

  @override
  List<MediaTitle> order(Iterable<MediaTitle> titles) {
    final List<MediaTitle> sorted = List<MediaTitle>.of(titles);
    sorted.sort((MediaTitle a, MediaTitle b) {
      final int byRating = b.rating.compareTo(a.rating);
      if (byRating != 0) return byRating;
      final DateTime? left = a.releaseDateTime;
      final DateTime? right = b.releaseDateTime;
      if (left != null && right != null) {
        final int byDate = right.compareTo(left);
        if (byDate != 0) return byDate;
      }
      final int byYear = b.year.compareTo(a.year);
      if (byYear != 0) return byYear;
      return a.id.compareTo(b.id);
    });
    return sorted;
  }
}

class NowPlayingRepository {
  NowPlayingRepository._();

  static final NowPlayingRepository instance = NowPlayingRepository._();

  NowPlayingOrdering ordering = const SampleNowPlayingOrdering();

  List<MediaTitle> order(Iterable<MediaTitle> titles) => ordering.order(titles);
}
