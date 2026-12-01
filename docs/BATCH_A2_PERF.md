# Batch A2 — performance (CR-45)

**Device:** Samsung SM-A217F, Android 12, 720 × 1600, density 280, 60 Hz.
**Build:** profile APK, `MOVEXA_FRAMES` recorder, budget 16.67 ms.
**Method:** each row is one 300-frame recorder window while scrolling. “Cold” is the
first window after launch/route change; “stable” is after warm-up. Percentiles are
engine FrameTiming build/raster/total. No number is estimated.

## M2 before / after

| Scenario | Before (M2 start) | After M2 (stable) | Target | Result |
|---|---|---|---|---|
| Home scroll — janky % | 32.8–39.6 | **9.5–14.8** | ≤15 | MET (stable) |
| Home scroll — p90 ms | 30.8–32.3 | **16.6–18.5** | ≤25.0 | MET |
| My List scroll — janky % | 16.8 | **0.7** | ≤15 | MET |
| My List scroll — p90 ms | 23.4 | **13.6** | ≤25.0 | MET |
| Home route settle — janky % | 36.1 | **12.1** | ≤15 | MET |
| Home route settle — p90 ms | 29.0 | **18.2** | ≤25.0 | MET |

First cold Home window after launch was 17.6 % / p90 21.3 ms — still above the
target and stated as such. Warm-up is the remaining cost; it is not claimed fixed.

### Build vs raster (stable windows)

| Scenario | build p50/p90/p99 | raster p50/p90/p99 | total p50/p90/p99 |
|---|---|---|---|
| Home scroll | 1.68 / 2.71 / 19.57 | 9.85 / 12.93 / 17.69 | 13.04 / 18.00 / 30.02 |
| Home scroll run 2 | 1.03 / 1.57 / 7.05 | 10.52 / 13.97 / 18.77 | 12.99 / 18.52 / 26.45 |
| My List scroll | 1.64 / 2.56 / 2.95 | 7.26 / 9.90 / 11.92 | 10.67 / 13.55 / 15.50 |
| Home route settle | 1.03 / 1.49 / 1.62 | 10.43 / 14.21 / 18.71 | 13.02 / 18.17 / 23.11 |

Raster is the dominant side; build p90 is now under 3 ms in every stable window.

## Causes fixed

1. **Whole-Home rebuild on every hero page change.** `onPageChanged` called
   `setState` in `HomeScreen`, rebuilding the hero, quick actions and all nine
   rails on every auto-rotation/swipe. The dots now listen to the PageController
   locally (`_PageDots`), and `_heroIndex` updates without a rebuild.
2. **Whole-shell rebuild on dock collapse.** Home reported collapse to
   `RootShell.setState`, which rebuilt all four tabs and Home again. The shell
   now holds a `ValueNotifier<bool>` and only the dock rebuilds.
3. **Home rebuild on top-bar visibility.** `_topBarVisible` was a State field
   changed by `setState` inside `_onScroll`. It is now a `ValueNotifier` consumed
   only by `HomeTopBar`; scroll ticks no longer rebuild the feed.
4. **Dock collapse setState in Home.** Collapse/expand now updates the notifier
   and the shell callback without rebuilding Home.
5. **Backdrop blur in Performance mode.** On now removes both dock/menu
   `BackdropFilter` layers instead of only halving sigma; the tinted glass,
   border, gradient and shadow remain, so the look is preserved without the
   full-surface GPU pass. This is the difference between 22 % and 15 % jank.
6. **Auto performance governor (CR-45d).** `FrameTimingRecorder` now emits a
   90-frame sample (about 1.5 s). Two consecutive bad samples (>15 % janky or
   p90 > 1.5 × interval) switch Auto to the reduced mode; six calm samples
   restore full effects. `ActivityManager.isLowRamDevice()` is read through a
   local method channel and starts Auto reduced on low-RAM devices. A manual
   On/Off is never overridden.

## Remaining

- Cold-start/jank warm-up: the first Home window after launch is ~17.6 %.
- p99 spikes up to ~30 ms remain (single long frames, not sustained).
- Auto activation was proven by unit tests and by the governor’s logged samples;
  the production phone no longer janks enough to trigger it during a normal
  scroll, so no on-device activation capture exists. On/Off and the low-RAM path
  are unit-tested.
- Release-APK PSS/swipe comparison is deferred to M8 (CR-45 second pass).

## Evidence files

- `build_logs/a2_m2_after_home.txt`, `a2_m2_after_home2.txt` — stable Home windows.
- `build_logs/a2_m2_test_full.log` — 216 tests green.
- PSS after the stable run: **156,778 KB** total (RSS 227,575 KB).
