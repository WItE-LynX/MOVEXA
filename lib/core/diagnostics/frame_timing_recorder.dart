import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// F4: profile-only frame timing. `dumpsys gfxinfo` cannot see Flutter frames
/// on the test device, so this recorder aggregates the engine's own
/// [FrameTiming] samples and prints one tagged summary line per scenario.
///
/// Everything is gated on [kProfileMode], a compile-time constant. In a
/// release build the recorder is not started and the tagged strings are
/// removed by the tree shaker; see `docs/FRAME_TIMING.md` for the proof.
class FrameTimingRecorder {
  FrameTimingRecorder._();

  static final FrameTimingRecorder instance = FrameTimingRecorder._();

  /// Logcat tag used by every summary line.
  static const String logTag = 'MOVEXA_FRAMES';

  /// Frames per summary window. At 60 Hz this is about five seconds.
  static const int windowFrames = 300;

  final Map<String, FrameTimingSamples> _samples =
      <String, FrameTimingSamples>{};
  final FrameTimingSamples _autoSamples = FrameTimingSamples();

  String _scenario = 'startup';
  double _refreshRate = 60;
  bool _running = false;
  int _framesSinceReport = 0;

  /// Latest window summary, for the Auto performance governor.
  ValueChanged<FrameTimingSummary>? onSummary;

  /// Short windows (about 1.5 s) used only by the Auto governor, so a bad
  /// stretch can be detected without waiting for the full report window.
  ValueChanged<FrameTimingSummary>? onSample;

  static const int autoSampleFrames = 90;

  bool get isRunning => _running;
  String get scenario => _scenario;

  /// Starts collecting. No-op outside a profile build.
  void start({double refreshRate = 60}) {
    if (!kProfileMode || _running) return;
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

  /// Names the scenario that subsequent frames belong to. Emits the previous
  /// scenario's summary before switching.
  void setScenario(String scenario) {
    if (!kProfileMode || !_running) return;
    final String next = scenario.trim().isEmpty ? 'unknown' : scenario.trim();
    if (next == _scenario) return;
    _emit(_scenario);
    _scenario = next;
    _framesSinceReport = 0;
  }

  void _onTimings(List<FrameTiming> timings) {
    if (!_running) return;
    final FrameTimingSamples samples = _samples.putIfAbsent(
      _scenario,
      FrameTimingSamples.new,
    );
    for (final FrameTiming timing in timings) {
      final double buildMs = timing.buildDuration.inMicroseconds / 1000;
      final double rasterMs = timing.rasterDuration.inMicroseconds / 1000;
      final double totalMs = timing.totalSpan.inMicroseconds / 1000;
      samples.add(buildMs: buildMs, rasterMs: rasterMs, totalMs: totalMs);
      _autoSamples.add(
        buildMs: buildMs,
        rasterMs: rasterMs,
        totalMs: totalMs,
      );
    }
    if (_autoSamples.length >= autoSampleFrames) {
      final FrameTimingSummary window = _autoSamples.summary(
        1000 / _refreshRate,
      );
      _autoSamples.clear();
      onSample?.call(window);
    }
    _framesSinceReport += timings.length;
    if (_framesSinceReport >= windowFrames) {
      _framesSinceReport = 0;
      _emit(_scenario);
    }
  }

  void _emit(String scenario) {
    final FrameTimingSamples? samples = _samples[scenario];
    if (samples == null || samples.length == 0) return;
    final double budgetMs = 1000 / _refreshRate;
    final FrameTimingSummary summary = samples.summary(budgetMs);
    debugPrint(
      '$logTag scenario="$scenario" frames=${summary.frames} '
      'refresh_hz=${_refreshRate.toStringAsFixed(1)} '
      'budget_ms=${budgetMs.toStringAsFixed(2)} '
      'build_p50=${_ms(summary.buildP50)} '
      'build_p90=${_ms(summary.buildP90)} '
      'build_p99=${_ms(summary.buildP99)} '
      'raster_p50=${_ms(summary.rasterP50)} '
      'raster_p90=${_ms(summary.rasterP90)} '
      'raster_p99=${_ms(summary.rasterP99)} '
      'total_p50=${_ms(summary.totalP50)} '
      'total_p90=${_ms(summary.totalP90)} '
      'total_p99=${_ms(summary.totalP99)} '
      'janky_pct=${summary.jankyPercent.toStringAsFixed(1)} '
      'worst_ms=${_ms(summary.worstMs)}',
    );
    onSummary?.call(summary);
    samples.clear();
  }

  static String _ms(double value) => value.toStringAsFixed(2);
}

/// Names frame-timing scenarios from route pushes and pops.
///
/// Routes created by [AppNavigator] carry a name; anything unnamed falls back
/// to its runtime type or to `shell` after a pop.
class FrameTimingNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _set(route.settings.name ?? route.runtimeType.toString());
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _set(previousRoute?.settings.name ?? 'shell');
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _set(newRoute?.settings.name ?? 'shell');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _set(previousRoute?.settings.name ?? 'shell');
  }

  void _set(String name) {
    if (!kProfileMode) return;
    FrameTimingRecorder.instance.setScenario(name);
  }
}

/// Fixed-size sample window with the percentile and jank maths kept separate
/// from the binding so it can be unit tested in debug mode.
class FrameTimingSamples {
  final List<double> _buildMs = <double>[];
  final List<double> _rasterMs = <double>[];
  final List<double> _totalMs = <double>[];

  int get length => _totalMs.length;

  void add({
    required double buildMs,
    required double rasterMs,
    required double totalMs,
  }) {
    _buildMs.add(buildMs);
    _rasterMs.add(rasterMs);
    _totalMs.add(totalMs);
  }

  void clear() {
    _buildMs.clear();
    _rasterMs.clear();
    _totalMs.clear();
  }

  FrameTimingSummary summary(double budgetMs) {
    if (_totalMs.isEmpty) {
      return const FrameTimingSummary.empty();
    }
    final List<double> build = List<double>.of(_buildMs)..sort();
    final List<double> raster = List<double>.of(_rasterMs)..sort();
    final List<double> total = List<double>.of(_totalMs)..sort();
    final int janky = budgetMs > 0
        ? total.where((double value) => value > budgetMs).length
        : 0;
    return FrameTimingSummary(
      frames: total.length,
      buildP50: _percentile(build, 0.50),
      buildP90: _percentile(build, 0.90),
      buildP99: _percentile(build, 0.99),
      rasterP50: _percentile(raster, 0.50),
      rasterP90: _percentile(raster, 0.90),
      rasterP99: _percentile(raster, 0.99),
      totalP50: _percentile(total, 0.50),
      totalP90: _percentile(total, 0.90),
      totalP99: _percentile(total, 0.99),
      jankyPercent: janky * 100 / total.length,
      worstMs: total.last,
    );
  }

  /// Nearest-rank percentile over an already sorted list.
  static double _percentile(List<double> sorted, double percentile) {
    final int index = ((sorted.length - 1) * percentile).round();
    return sorted[index];
  }
}

/// One window's summary in milliseconds.
class FrameTimingSummary {
  const FrameTimingSummary({
    required this.frames,
    required this.buildP50,
    required this.buildP90,
    required this.buildP99,
    required this.rasterP50,
    required this.rasterP90,
    required this.rasterP99,
    required this.totalP50,
    required this.totalP90,
    required this.totalP99,
    required this.jankyPercent,
    required this.worstMs,
  });

  const FrameTimingSummary.empty()
      : frames = 0,
        buildP50 = 0,
        buildP90 = 0,
        buildP99 = 0,
        rasterP50 = 0,
        rasterP90 = 0,
        rasterP99 = 0,
        totalP50 = 0,
        totalP90 = 0,
        totalP99 = 0,
        jankyPercent = 0,
        worstMs = 0;

  final int frames;
  final double buildP50;
  final double buildP90;
  final double buildP99;
  final double rasterP50;
  final double rasterP90;
  final double rasterP99;
  final double totalP50;
  final double totalP90;
  final double totalP99;
  final double jankyPercent;
  final double worstMs;
}
