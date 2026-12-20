import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../settings/app_settings.dart';

/// Janky share and p90 frame span for one lightweight frame-health window.
///
/// Kept separate from the profile-only `FrameTimingRecorder` so release builds
/// can feed the Auto performance governor without carrying the recorder's
/// `MOVEXA_FRAMES` diagnostics or log tag.
@immutable
class ReleaseFrameHealthSummary {
  const ReleaseFrameHealthSummary({
    required this.frames,
    required this.budgetMs,
    required this.jankyPercent,
    required this.p90Ms,
  });

  factory ReleaseFrameHealthSummary.fromTotalSpansMs(
    Iterable<double> totalSpansMs, {
    required double refreshRate,
  }) {
    final List<double> totals = <double>[
      for (final double value in totalSpansMs)
        if (value.isFinite && value >= 0) value,
    ]..sort();
    final double hz =
        refreshRate.isFinite && refreshRate > 0 ? refreshRate : 60;
    final double budgetMs = 1000 / hz;
    if (totals.isEmpty) {
      return ReleaseFrameHealthSummary(
        frames: 0,
        budgetMs: budgetMs,
        jankyPercent: 0,
        p90Ms: 0,
      );
    }
    final int janky =
        totals.where((double value) => value > budgetMs).length;
    final int p90Index = ((totals.length - 1) * 0.90).round();
    return ReleaseFrameHealthSummary(
      frames: totals.length,
      budgetMs: budgetMs,
      jankyPercent: janky * 100 / totals.length,
      p90Ms: totals[p90Index],
    );
  }

  final int frames;
  final double budgetMs;
  final double jankyPercent;
  final double p90Ms;
}

/// Release-safe frame-health monitor for the Auto performance governor.
///
/// The profile-only `FrameTimingRecorder` prints tagged timing reports. A
/// release build has no such diagnostics, but Auto still needs short windows
/// of the engine's own frame timings so sustained jank can switch on the
/// reduced mode and calm windows can restore full effects. Only a small
/// fixed-size window of total spans is kept in memory.
class ReleaseFrameHealthMonitor {
  ReleaseFrameHealthMonitor({required this.settings});

  /// About 1.5 s at 60 Hz, matching the profile Auto sample window.
  static const int windowFrames = 90;

  final AppSettingsController settings;
  final List<double> _totalsMs = <double>[];
  double _refreshRate = 60;
  bool _running = false;

  bool get isRunning => _running;

  /// Starts collecting. No-op outside a release build.
  void start({double refreshRate = 60}) {
    if (!kReleaseMode || _running) return;
    _running = true;
    if (refreshRate.isFinite && refreshRate > 0) {
      _refreshRate = refreshRate;
    }
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void stop() {
    if (!_running) return;
    _running = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!_running) return;
    for (final FrameTiming timing in timings) {
      _totalsMs.add(timing.totalSpan.inMicroseconds / 1000);
      if (_totalsMs.length >= windowFrames) {
        _emitWindow();
      }
    }
  }

  void _emitWindow() {
    final ReleaseFrameHealthSummary summary =
        ReleaseFrameHealthSummary.fromTotalSpansMs(
      _totalsMs,
      refreshRate: _refreshRate,
    );
    _totalsMs.clear();
    if (summary.frames == 0) return;
    settings.noteFrameSummary(
      jankyPercent: summary.jankyPercent,
      totalP90Ms: summary.p90Ms,
      budgetMs: summary.budgetMs,
    );
  }
}
