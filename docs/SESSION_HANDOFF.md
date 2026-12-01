# MOVEXA — session handoff

**Updated:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A — STEP 0 fixes, STEP 1 plan/spec, STEP 2 CR-25–CR-34, STEP 3 device checks, STEP 4 report.
**Stop reason:** the user asked to stop device work and produce the report. Batch B was not started.

## Position

| Step | Status |
|---|---|
| STEP 0 baseline and fixes | DONE — commit `cb0e435`, tag `phase4.1-baseline` on `a658589` |
| STEP 1 plan and spec | DONE — SPEC_V2 commit `82fc973`; `docs/BATCH_A_PLAN.md` |
| STEP 2 M1 launch / Who's watching | DONE — `f911633` |
| STEP 2 M2 home, rails, language | DONE — `92a2a7e` |
| STEP 2 M3 design and theme | DONE — `cc865be` |
| STEP 2 M4 settings | DONE — `c1d3d83` |
| STEP 2 M5 remaining local surfaces | DONE — `1254183` |
| Scan cleanups | DONE — `41598d7` |
| STEP 3 device checks | PARTIAL — captures collected, USB dropped twice; document written |
| STEP 4 report and handoff | DONE — this file + `docs/BATCH_A_REPORT.md` |

Code state at handoff: `41598d7` (`batch A: scan cleanups`); only docs and uncommitted captures/build logs on top.

## Quality gates

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | 206 passed |
| Debug APK | Built |
| Profile APK | Built, frame recorder present |
| arm64 release APK | Built, `MOVEXA_FRAMES` absent |
| Secrets / Firebase / keystores | None; `C:\MOVEXA_KEYS` untouched; debug signing only |
| Network calls in `lib/` | None (`http`, `HttpClient`, `WebSocket`, URLs = 0) |
| Raw hex / font sizes outside theme | 0 |
| Reference artwork / brand logos | None copied; provider tiles are neutral initials |

## APKs

| APK | Bytes | SHA-256 |
|---|---|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | 110,299,358 | `04D079AF12BD782C010D2BE400B844F2B8CEBBF7A93ACBC1CE105410AE0049CB` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | 30,714,742 | `809D8DC871CE4FA75C3D8739CB5C32C21EC72D04AC763359BE1867E11B18B641` |
| `build\app\outputs\flutter-apk\app-debug.apk` | 177,523,153 | `3F08CFEBB418495885F2CB6B878091BDCD47C2E853473ECCAD6BFDD7B38D5B85` |

Profile and release use `--build-number 100` (BA-D36); debug is the normal build.

## Device run

**Device:** Samsung SM-A217F, Android 12 / SDK 31, 720 × 1600, density 280, 1.5 GB free.
**Install:** profile APK via `adb install -r -d` (downgrade flag needed; the phone had a newer versionCode).
**Capture folder:** `D:\MOVEXA\visual_ref\verify\` (not committed).
**Frame recorder:** present in profile, absent in arm64 release `libapp.so`.

Verified on device: launch animation sequence (477-frame recording), Who's watching title/tagline/You-Add 42.3 dp gap/glass Login pill/saved avatar and name, first-launch content-language sheet, Home order in Movies & Series, neutral provider row and gating, rating/language badges and `[English]` suffix, switcher type list, S14 inbox (groups, read, clear, empty, restore).

Partial: system-splash X was black in `screenrecord`; Who's watching background rotation not sampled; Continue Watching row absent while My List showed a legacy 68 %; full nine-rail count and Customise Home not measured; My List cross-type isolation not re-tested; T-01 About build stamp not read.

Blocked by USB disconnect: S80, S84, S74, S52 grid, S91 provider page, filter sheet, Light theme, Reset all, profile lift look, gallery pickers, arm64 release install and release performance, `/sdcard/MOVEXA_TEST/` cleanup.

## Performance (profile, 60 Hz, budget 16.67 ms)

| Surface | Frames | Total p50/p90/p99 | Janky % | Worst ms | PSS |
|---|---|---|---|---|---|
| Home scroll | 304 | 15.21 / 34.96 / 52.27 | 43.4 % | 62.09 | 149,909 KB |
| My List scroll | 305 | 15.94 / 35.61 / 50.03 | 45.6 % | 70.32 | 150,046 KB |
| S14 inbox | 28 | 14.27 / 49.42 / 65.22 | 39.3 % | 65.22 | — |
| Home/route settle | 300 | 18.63 / 36.56 / 47.90 | 57.0 % | 51.24 | 149,909 KB |

Release comparison was not run. The three worst measured surfaces are Home/route settle, My List scroll and Home scroll.

## Status summary

- CR DONE: CR-25, CR-26, CR-27, CR-30 (4).
- CR PARTIAL: CR-28 (progress store but Continue row not captured; legacy history shows 68 % in My List), CR-29 (implementation/tests complete; device rail count and Customise Home not measured) (2).
- CR UNVERIFIED-ON-DEVICE: CR-31, CR-32, CR-33, CR-34 (4).
- New surfaces DONE: S14, first-launch language sheet (2).
- New surfaces UNVERIFIED-ON-DEVICE: S80, S84, S74, S52, S91 (5).
- Nothing is claimed DONE without a test name or a device capture.

## Deferred / (B) list — do not build without input

Chat, shared watchlists, account deletion/export, real-money Premium, Visual and Songs, provider/extension/source system (Sources stays a placeholder), cloud sync, Supabase, Google login, Discord, AniList, TV pairing, Cast, Senpai roaming. Login stays “Not configured”.

The user must provide or decide:

1. A real source/player backend before player and reader settings marked “wired later” can act (quality, PiP, background play, cache clear, app lock).
2. Optional official provider logos in `D:\MOVEXA\user_assets\streaming_logos\<provider-id>.png`; brand-use terms are the user's responsibility. Neutral tiles remain the default.
3. Any additional open-licence font files; the app currently bundles Inter, Nunito and Noto Sans. Nothing was downloaded.
4. Account/auth backend if Login, Premium or sync should become real.
5. Reconnect the phone (authorised `RZ8N824RNGF`) to finish the device-only checks and release comparison.

## Next session — exact steps

1. Confirm `adb devices -l` shows the phone as `device`.
2. Install `app-profile.apk` with `-r -d`; reopen S80, S84, S74, S52, S91, provider page, filter sheet, Light theme, Reset all; capture screenshots/dumps.
3. Measure Search, Home → detail and dock collapse with `MOVEXA_FRAMES` + PSS; open a title/player to write real progress and re-check Continue Watching; count rails per type and open Customise Home.
4. Install the arm64 release APK and repeat Home, My List and S14 for the release comparison.
5. Pull captures, then `adb shell rm -rf /sdcard/MOVEXA_TEST`.
6. Update `docs/BATCH_A_DEVICE_CHECKS.md` and `docs/BATCH_A_REPORT.md`; commit docs without captures.

## Key files

- `docs/BATCH_A_REPORT.md` — final CR/surface report and scans.
- `docs/BATCH_A_DEVICE_CHECKS.md` — measurements, T-check subset, performance.
- `docs/BATCH_A_DECISIONS.md` — BA-D01–D37 judgement calls.
- `docs/BATCH_A_PLAN.md` — scope, visual references, milestone order.
- `docs/BATCH_A_STATE.md` — step-by-step state.
- `docs/DESIGN_AUDIT.md` — CR-32 audit and per-screen retrofit.
- `lib/core/settings/app_settings.dart` — settings, progress, inbox, transfer.
- `lib/features/home/home_screen.dart` — Home order, Continue row, switcher.
- `lib/core/navigation/app_route.dart` — 76-route catalogue and dock tabs.
- `test/batch_a_m1_test.dart` … `batch_a_m5_test.dart` — Batch A tests.

## Rules that still apply

No network or downloads, no secrets, no keystores or `key.properties`, `C:\MOVEXA_KEYS` untouched, kit and `user_assets` read-only. Effects must honour reduce motion, Animation level and Performance mode. Log new judgement calls in `docs/BATCH_A_DECISIONS.md`. Captures and `build_logs\` stay out of git. Do not start Batch B.
