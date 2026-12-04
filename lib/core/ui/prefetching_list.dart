import 'package:flutter/widgets.dart';

import '../network/artwork_cache.dart';

/// CR-63(c): warms the first page of a rail or grid and the next page when the
/// surface is about 70 % scrolled.
///
/// The child stays a lazy builder; this widget only listens to its scroll
/// notifications and never rebuilds it. [signature] changes when the data set
/// changes so a new chip, filter or result resets the prefetch window.
class PrefetchingList extends StatefulWidget {
  const PrefetchingList({
    super.key,
    required this.urls,
    required this.cacheWidth,
    required this.signature,
    required this.child,
    this.cacheHeight,
    this.batch = 4,
  });

  final List<String?> urls;
  final int cacheWidth;
  final int? cacheHeight;
  final String signature;
  final Widget child;
  final int batch;

  @override
  State<PrefetchingList> createState() => _PrefetchingListState();
}

class _PrefetchingListState extends State<PrefetchingList> {
  int _prefetchedThrough = 0;

  @override
  void initState() {
    super.initState();
    _scheduleInitialPrefetch();
  }

  @override
  void didUpdateWidget(covariant PrefetchingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signature != widget.signature) {
      _prefetchedThrough = 0;
      _scheduleInitialPrefetch();
    }
  }

  void _scheduleInitialPrefetch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefetchThrough(widget.batch);
    });
  }

  void _prefetchThrough(int end) {
    final int safeEnd = end.clamp(0, widget.urls.length);
    if (safeEnd <= _prefetchedThrough) return;
    ArtworkCache.precacheAll(
      context,
      widget.urls.sublist(_prefetchedThrough, safeEnd),
      width: widget.cacheWidth,
      height: widget.cacheHeight,
    );
    _prefetchedThrough = safeEnd;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (!ArtworkCache.atPrefetchPoint(notification.metrics)) return false;
    final int start = ArtworkCache.nextPrefetchIndex(widget.urls.length, 0.7);
    final int end = (start + widget.batch).clamp(0, widget.urls.length);
    _prefetchThrough(end);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.child,
    );
  }
}
