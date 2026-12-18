# Frame timing

F4 replaces the unusable `dumpsys gfxinfo` numbers with the Flutter engine's
own `FrameTiming` samples. On the SM-A217F, `gfxinfo` reports
`Total frames rendered: 0` for this SurfaceView-based app, so jank cannot be
measured with HWUI. The profile-only recorder aggregates build and raster
durations and prints one tagged summary line to logcat. A separate,
lightweight release-safe monitor (see “Release Auto governor” below) feeds the
Auto performance mode without printing or carrying the recorder's tag.

## Build and install

```powershell
cd D:\MOVEXA\app
flutter build apk --profile
adb install -r build\app\outputs\flutter-apk\app-profile.apk
```

Debug builds stay silent (`kProfileMode` is false). Release builds compile the
recorder out; see “Release exclusion” below.

## Read the output

```powershell
adb logcat -c
adb logcat | Select-String "MOVEXA_FRAMES"
```

On a bash shell use `adb logcat | grep MOVEXA_FRAMES`. Leave the app on one
scenario and scroll or navigate for at least five seconds. A summary is
printed every 300 frames and whenever the scenario changes (for example when
a detail page is pushed or popped).

Example line:

```
MOVEXA_FRAMES scenario="tab-home" frames=300 refresh_hz=60.0 budget_ms=16.67
build_p50=2.10 build_p90=4.80 build_p99=9.40 raster_p50=3.30 raster_p90=7.10
raster_p99=12.60 total_p50=5.60 total_p90=12.20 total_p99=22.80
janky_pct=8.7 worst_ms=41.30
```

| Field | Meaning |
|---|---|
| `scenario` | Current screen or tab; see the list below |
| `frames` | Frames in this window (300 unless the scenario changed) |
| `refresh_hz` | Display refresh rate read from the Flutter view |
| `budget_ms` | `1000 / refresh_hz`; 16.67 ms at 60 Hz |
| `build_p50/90/99` | UI-thread build time percentiles, milliseconds |
| `raster_p50/90/99` | Raster-thread time percentiles, milliseconds |
| `total_p50/90/99` | End-to-end frame span percentiles, milliseconds |
| `janky_pct` | Frames whose `totalSpan` exceeds `budget_ms` |
| `worst_ms` | Slowest `totalSpan` in the window |

Percentiles use nearest-rank over the sorted window. `janky_pct` is the
strictly-over-budget share, so a frame exactly on the budget is not janky.

## Scenario names

| Source | Name |
|---|---|
| Dock tab selected | `tab-home`, `tab-myList`, `tab-sources`, `tab-profile` |
| Route pushed by `AppNavigator.push` | Enum name, e.g. `s29Detail`, `s05Search` |
| Concrete screen pushed by `AppNavigator.pushScreen` | Runtime type, e.g. `TitleDetailScreen`, `MangaReaderScreen` |
| Pop back to an unnamed root route | `shell` |
| Before the first route is named | `startup` |

The tab names are set by `RootShellState._onTabSelected`. Route names are set
by `FrameTimingNavigatorObserver`, which is only installed when
`kProfileMode` is true.

## Release exclusion

The recorder is guarded three ways:

1. `main.dart` only calls `FrameTimingRecorder.instance.start()` inside
   `if (kProfileMode)`.
2. `MaterialApp.navigatorObservers` only contains
   `FrameTimingNavigatorObserver` when `kProfileMode` is true.
3. Every `setScenario` call site is inside an `if (kProfileMode)` branch.

`kProfileMode` is a compile-time constant, so the AOT tree shaker removes the
recorder and its `MOVEXA_FRAMES` string from release builds.

Proof from the STEP 0 builds (1 December 2026), scanning every entry inside
each APK for the literal bytes `MOVEXA_FRAMES`:

| APK | Result | Entries containing the tag |
|---|---|---|
| `app-profile.apk` | FOUND | `lib/arm64-v8a/libapp.so`, `lib/armeabi-v7a/libapp.so`, `lib/x86_64/libapp.so` |
| `app-arm64-v8a-release.apk` | ABSENT | none |

Re-run the scan with a small Python script:

```python
import sys, zipfile
needle = b"MOVEXA_FRAMES"
for path in sys.argv[1:]:
    with zipfile.ZipFile(path) as archive:
        hits = [name for name in archive.namelist()
                if needle in archive.read(name)]
    print(path, "FOUND" if hits else "ABSENT", hits)
```

## Release Auto governor

Auto performance mode still needs short frame windows in release builds, so
`lib/core/diagnostics/release_frame_health.dart` provides a separate
`ReleaseFrameHealthMonitor`:

- Only runs when `kReleaseMode` is true; `start()` is a no-op in debug,
  profile and tests. Debug/profile Auto samples keep coming from
  `FrameTimingRecorder.onSample`.
- Keeps a 90-frame window (about 1.5 s at 60 Hz) of total spans and computes
  the same strictly-over-budget jank share and nearest-rank p90, using the
  display refresh rate read at startup (60 Hz fallback).
- Calls `AppSettingsController.noteFrameSummary(...)` so two janky windows
  enable the reduced Auto mode and six calm windows restore full effects.
- Does not use `FrameTimingRecorder`, its navigator observer or the
  `MOVEXA_FRAMES` tag, so the release tree-shaking proof below is unchanged.

## Limits

- Only profile builds record tagged `MOVEXA_FRAMES` diagnostics; release
  carries only the bounded Auto governor monitor. Debug timings are not
  representative.
- The window resets after each summary, so two consecutive lines are two
  separate five-second windows, not a running total.
- `FrameTiming` is engine data. It includes vsync wait in `totalSpan`, which
  is the same convention as Flutter's performance overlay.
