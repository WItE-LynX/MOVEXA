# Batch A — state

**Updated:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Position:** STEP 0 DONE. STEP 1 DONE. STEP 2 M1 DONE. Next: STEP 2, milestone M2 (CR-27–CR-30).

## Baseline

| Item | Value |
|---|---|
| Tagged commit | `a658589` — `docs: Phase 4.1 device test report (T-01..T-24)` |
| Tag | `phase4.1-baseline` |
| App backup | `D:\MOVEXA_BACKUPS\app_pre_batchA_2026-12-01.zip` (323,323,674 bytes) |
| App SHA-256 | `66735149D754B6D33C9C7FF91FF450CA56651EC1F5178EEB10725F41F21D3074` |
| SPEC_V2 backup | `D:\MOVEXA_BACKUPS\SPEC_V2_pre_batchA_2026-12-01.zip` (227,344 bytes) |
| SPEC_V2 SHA-256 | `C97FDC5863FEAF0F59E047AC146579B420D325B54CAC0358076EAE34BB7A4CC3` |
| App zip contents | 2,836 entries; no `build/`, no `.dart_tool/`, no keystore or `key.properties` (only `android/key.properties.example`) |

## STEP 0 — Baseline and fixes: DONE

| Item | Status | Evidence |
|---|---|---|
| Tag `phase4.1-baseline` | DONE | `git tag --list` shows the tag on `a658589` |
| Backups + SHA-256 | DONE | table above; zips verified with `ZipFile` entry scan |
| F1 Home top bar after tab switch | DONE | `HomeScreenState.onTabShown()` called by `RootShellState._onTabSelected`; offset-0 guard in `_onScroll`; test `returning to the Home tab restores a hidden top bar` |
| F2 manga reader top bar overlap | DONE | PageView padded below `AppSizes.readerTopBarHeight`; test `manga page view starts below the fixed top bar` |
| F3 novel reader bottom overlap | DONE | 136 dp inset reserved in the scroll padding; test `novel scroll reserves the fixed bottom control bar`; decision BA-D02 |
| F4 profile frame-timing recorder | DONE | `lib/core/diagnostics/frame_timing_recorder.dart`; p50/p90/p99 build + raster, janky %, `MOVEXA_FRAMES`; `docs/FRAME_TIMING.md` |
| F4 release compile-out proof | DONE | `MOVEXA_FRAMES` FOUND in `app-profile.apk` (`lib/*/libapp.so`), ABSENT in `app-arm64-v8a-release.apk` |
| `flutter analyze` | DONE | 0 issues |
| `flutter test` | DONE | 131 tests passed |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` |
| Profile APK | DONE | `build\app\outputs\flutter-apk\app-profile.apk` (103,069,594 bytes) |
| Release split APKs | DONE | `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk`, `app-x86_64-release.apk` |
| Milestone commit | DONE | `batch A: baseline and fixes` |

## STEP 1 — Plan and spec: DONE

| Item | Status | Evidence |
|---|---|---|
| A/B classification | DONE | `docs/BATCH_A_PLAN.md` §1 |
| CR-25–CR-34 recorded | DONE | `SPEC_V2/12_CHANGE_REQUESTS.md`; 34 CR rows |
| S91 Streaming provider | DONE | new spec; register counts 91 files / 85 active / 6 archived / 19 new |
| Decisions | DONE | `SPEC_V2/00_DECISIONS_LOCKED.md` §8, D-TOK-46–55 |
| Counts | DONE | `00_README.md` §6; 85 register rows match 85 active files |
| Spec commit | DONE | `82fc973` — `batch A: plan and change requests` |
| Milestone plan | DONE | `docs/BATCH_A_PLAN.md` M1–M5 + verification |

## STEP 2 — M1 launch and Who’s watching: DONE

| Item | Status | Evidence |
|---|---|---|
| CR-25 split launch mark | DONE | `lib/features/startup/launch_mark.dart`: hand-off X, two clipped halves arrive, 1.0→1.08 pop, accent glow, 2.5 dp shake for 120 ms, hold, 1.2× zoom |
| CR-25 Full / Short / Off | DONE | `LaunchAnimationMode`; Full 2,600 ms, Short 1,400 ms, Off/static 1,600 ms; `AppDurations.launchFull/Short/Static` |
| CR-25 reduce motion | DONE | Single fade of the final X; no split, glow, shake or haptic |
| CR-25 warm resume | DONE | Pause/resume during the launch surfaces routes straight to Who’s watching without replaying |
| CR-25 haptic | DONE | One tick when progress crosses the impact boundary; frame-drop safe; honours `hapticsEnabled` |
| CR-25 setting migration | DONE | Old boolean true→Full, false→Off; explicit stored mode wins; backup export/import keeps both keys |
| CR-26 title and tagline | DONE | Title 33 sp / w600; tagline `AppStrings.tagline` 12 dp below; `profile-tagline` key |
| CR-26 You/Add gap | DONE | 42 dp vs old 32 dp (+31 %); `profile-tile-gap` key |
| CR-26 glass Login pill | DONE | Blur + gradient border, login icon, “Log in”, static “Not configured” hint, press scale, semantics label |
| CR-26 saved identity | DONE | Picker reads `profileName`, `profileInitials`, `profileAvatarPath`; missing file falls back to initials |
| CR-26 backgrounds | DONE | All 60 user pictures bundled as 1080 px WebP q80, 8,545,886 B (8.15 MB); originals untouched |
| Re-runnable optimiser | DONE | `tools/optimize_backgrounds.py` regenerates WebPs, `profile_background_assets.g.dart`, `PROFILE_BACKGROUND_MANIFEST.json` and the `ASSET_INDEX.md` section |
| Tests | DONE | 149 passed, including `batch_a_m1_test.dart`, rewritten `startup_test.dart`, profile picker/settings updates |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,291,452 bytes) |
| Milestone commit | DONE | `batch A: M1 launch and who's watching` |

## Next move (STEP 2 — M2)

1. CR-29: nine named rails per type, shared filter sheet, filters on Search/Genres/provider pages.
2. CR-30: first-launch content-language sheet, badge placement, title suffix, varied mock availability.
3. CR-28: per-profile progress store, type-scoped Continue Watching/Reading, resume/remove, readers/player writes, debug seed.
4. CR-27: Home order, Streaming services row, See All grid, provider pages, original tiles and optional user logos.
5. Run `flutter analyze`, `flutter test`, debug APK; commit `batch A: M2 home, rails and language`.

## Working tree

STEP 0, STEP 1 and M1 are committed. Captures and `build_logs\` remain uncommitted by design.
