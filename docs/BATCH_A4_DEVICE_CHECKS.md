# Batch A4 — device checks

**Date:** 5 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi, 60 Hz — **not attached** at the time of this pass (`adb devices` empty;
only Windows, Chrome and Edge are visible to Flutter). Fix: reconnect the phone,
enable USB debugging, accept the authorisation prompt, then re-run
`adb devices` and this file.
**Profile build:** `build\app\outputs\flutter-apk\app-profile.apk`,
**151,234,652 B**, SHA-256
`630FC10B369D0E8E4994C1248FC78ED3B75DF392680B2BFE76B102F45A7F9666`
(AniList off; local placeholder catalogue; `MOVEXA_FRAMES` recorder).
**Release build:** `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`,
**92,673,629 B**, SHA-256
`1B57C91961429FE79D35B9E7723250156322C8CE4679FFB0F9E2E9450E16B17B`
(`flutter build apk --release --split-per-abi`; no keystore created).
**Captures:** `/sdcard/MOVEXA_TEST/`, pulled to `build_logs\` and deleted from
the phone. Earlier M6 captures were deleted; M7 captures still on the phone
could not be cleaned because the device is absent.

Status vocabulary for this file: **DONE** = observed on the device;
**BLOCKED** = no device, so not observed; **MANUAL** = cannot be automated under
the ADB whitelist; **UNVERIFIED-ON-DEVICE** = code/test only.

## Important build note

Live AniList was disconnected at the owner's request after the first M7 profile
run. Home now renders the exact nine CR-57/CR-58 rails from the local
placeholder catalogue (`MockHomeRepository` → `homeRailsFor(type)`); the nine
labels/ids are asserted for all four types by
`test/batch_a4_m7_test.dart` ("Home uses the local placeholder feed while
metadata is off"). Artwork on these rails is the deterministic local gradient,
so the final build has no remote decode work and no network metadata call.

## Device checks

| ID | Check | Status | Evidence / note |
|---|---|---|---|
| CR-54a | Osage first and marked Free; Hitori 90 tokens; unlock through tokens | BLOCKED | M6 APK evidence `a4_m6_start2.png`; M5 tests pass. Not re-run on final build. |
| CR-54b | Smooth state transitions, no pops, capped frame rate | BLOCKED | Automated state/behaviour tests pass; visual smoothness needs a screen recording. |
| CR-54c | 550 ms hold menu, one-tap close, sit ≈20 s then automatic, drag/double tap interrupts | BLOCKED | `batch_a4_m5_test.dart` 14 passing; the 20 s clock is test-covered. |
| CR-54d | Eight vector effects, pooled/capped, reduce-motion and Performance aware | BLOCKED | Pool/painter tests pass; visual effect capture pending. |
| CR-54e | Frame sequences and touch behaviour on device | BLOCKED | No device. |
| CR-55 | Dock collapses into the fixed round button on Home, My List, Search, title, Settings; toggle On by default | BLOCKED | M1 regression tests pass; earlier M6/M7 device captures exist, final build not re-run. |
| CR-56 | No streaming row, See All, provider page, provider chips, settings or logos anywhere | BLOCKED | Source/asset scans pass; the APK device check is pending. |
| CR-57 | Movies & Series exact 9 rails and chip sets; chip changes content; Customise Home lists them | BLOCKED | Automated rail-order/chip/filter tests pass; local feed uses the same catalogue. |
| CR-58 | Anime, Manga, Novel exact 9 rails and chip sets; chips filter; Kids Mode | BLOCKED | `batch_a4_m3_test.dart`; final visual check pending. |
| CR-59 | Two-pane See All at 360 dp, 411 dp and 1080×2256; left options, right grid, Filters badge; simple grid for no-chip rails | BLOCKED | Widget tests cover both layouts and overflow; device widths not captured. |
| CR-60 | Ten-section filter sheet from See All, Search and Genres; live count, reset, chips, no contradictions | BLOCKED | `batch_a4_m4_test.dart`; device check pending. |
| CR-61 | Tokens tab cards in profile and release; daily, ad, invite, redeem, history; release "coming with accounts" | BLOCKED | M6 device captures exist; release final build not installed. |
| CR-62 | Like heart works and persists; demo count only in debug/profile; notifications group toggles filter S14 | BLOCKED | `batch_a4_m6_test.dart`; M6 captures exist. |
| CR-63a | Shared gentle page transition; reduce-motion disables it | BLOCKED | `batch_a4_m7_test.dart` transition tests. |
| CR-63b | Rails, chips, See All and Tokens share the theme; no raw hex/font size added | BLOCKED | Static scan; visual consistency not judged. |
| CR-63c | Home, My List, route settle, See All and title at ≤15 % jank and p90 ≤25 ms in profile | PARTIAL | Home 2.0 %/14.84 ms, reversal 5.3 %/15.42 ms, My List 3.3–5.6 % on the local profile build. See All/title/route settle not re-measured. |
| CR-63d | APK bytes/SHA-256 and 53.5 MB companion payload | PARTIAL | Payload 53,547,587 B verified; APK hashes in the report. |

## Regression subset (the 24 T-checks)

| Area | Status | Note |
|---|---|---|
| Launch/profile picker/Who's watching | BLOCKED | M6 device pass only. |
| Home hero, dock and rails | PARTIAL | Earlier M7 captures (`build_logs\a4_m7_live1.png`, `_live2.png`, `_warm.png`, `_top3.png`); final AniList-off build not captured. |
| Search, Genres and Filters | BLOCKED | Widget tests pass. |
| My List and Downloads | BLOCKED | Widget tests pass. |
| Title detail, Episodes, Comments, Like | BLOCKED | M6 like capture only. |
| Player, Manga and Novel readers | MANUAL | File picker needs a user-picked local file. |
| Tokens/Premium and Companions | BLOCKED | M6 captures; final build pending. |
| Settings, notifications, Kids Mode | BLOCKED | Widget tests pass. |
| Trailer/YouTube notice | MANUAL | Needs the real network and audio judgment. |

## Performance evidence available

Profile build with `MOVEXA_FRAMES`, 60 Hz (16.67 ms budget), AniList off:

| Scenario | Janky | p90 | Frames | File |
|---|---:|---:|---:|---|
| Home steady scroll | 2.0 % | 14.84 ms | 306 | `build_logs\a4_m7_home_scroll1.txt` |
| Home first pass | 17.4 % | 19.95 ms | 304 | same |
| Home rapid reversal | 5.3 % | 15.42 ms | 300 | `build_logs\a4_m7_home_reversal1.txt` |
| My List | 3.3 % / 5.6 % | 15.67 / 16.18 ms | 301 / 302 | `build_logs\a4_m7_mylist2.txt` |

A3 baseline: Home median 3.3 % / p90 14.16 ms. The 17.4 % first pass is a cold
first-scroll window; the steady state is below the 15 % target. PSS on the final
build could not be captured (`dumpsys meminfo` needs the device).

## Settings audit

`docs\SETTINGS_AUDIT.md` was refreshed for A4: **54 WIRED, 0 WIRED-LATER,
29 REMOVED**; `test/settings_registry_test.dart` passes. No new A4 setting is
stored without a reader. The online-metadata row still exists and persists, but
with AniList disconnected it has no visible network effect in this build — that
copy/behaviour needs the Batch B metadata decision (ASK).

## Cleanup

- Earlier M6 phone captures were deleted from `/sdcard/MOVEXA_TEST`.
- M7 captures `a4_m7_live1.png`, `a4_m7_live2.png`, `a4_m7_warm.png`,
  `a4_m7_back1.png`, `a4_m7_top*.png`, `a4_m7_detail1.png` remain on the phone
  and must be pulled/deleted when the device reconnects.
- Build outputs and `build_logs\` are not committed.
