# Batch A — state

**Updated:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Position:** STEP 0 DONE. Next: STEP 1 (plan). No later step has started.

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

## Next move (STEP 1 — PLAN)

1. Read `SPEC_V2\07_PHASE_PLAN_V2.md`, the screen-spec index, `docs\PHASE4_1_REPORT.md` and `docs\DEVICE_TEST_REPORT.md`.
2. Split every remaining screen/dialog/feature into (A) buildable now and (B) blocked on account/backend/provider/source/TV/Cast/Discord/AniList/payment.
3. Record CR-25..CR-34 in `SPEC_V2\12_CHANGE_REQUESTS.md`, update affected screen specs and decision files, recompute counts, commit the spec.
4. Write `docs\BATCH_A_PLAN.md` with milestones M1..M5+ and the visual-reference table.
5. Continue immediately into STEP 2.

## Working tree

STEP 0 code, tests and docs are committed in `batch A: baseline and fixes`.
Captures and `build_logs\` remain uncommitted by design.
