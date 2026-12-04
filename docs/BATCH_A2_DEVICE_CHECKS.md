# Batch A2 — device checks

**Date:** 4 December 2026 (compiled at Batch A3 close from the A2 milestone
captures; no new A2-only pass was run).
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi (≈411 × 860 dp), 60 Hz.
**Builds:** A2 profile/debug builds were used per milestone; the final A3
profile and release builds are recorded in `BATCH_A3_REPORT.md`.
**Captures:** `build_logs\a2_*` and `D:\MOVEXA\visual_ref\verify\` (not committed).

This file closes the Batch A2 STEP 3 document that was still open when A3
started. It aggregates evidence already recorded in `docs\BATCH_A2_STATE.md`
and the A3 extras; it does not invent new passes.

## Per-CR device checks

| CR | Check | Status | Evidence |
|---|---|---|---|
| CR-35 | Taller hero reaches the tiles line; wide/zoomed posters; fades clean | PASS | `a2_m8_07_home_light_fixed.png`; hero height tests in `batch_a2_m1_test.dart`; measured 0.58 fraction in `BATCH_A2_STATE.md` M1. |
| CR-36 | Dock is Home, My List, Tokens, Profile + round switcher; no Sources | PASS | `a2_m7_01_home_migrated.png`, `a2_m8_07_home_light_fixed.png`; `batch_a2_m1_test.dart` / `navigation_test.dart`. |
| CR-37 | Three launch designs, live preview, Full/Short/Off, launcher aliases | PASS | `a2_m3_contact_x_preview.png`, `_m_preview.png`, `_dragon_preview.png`; cold-launch videos and alias proof in `BATCH_A2_STATE.md` M3. |
| CR-38 | Type/origin/language badges and no fake language on Manga/Novels | PASS | `a2_m4_*` type captures; `batch_a2_m1_test.dart` + catalogue validation. |
| CR-39 | Type-aware filters with counts, active chips and Reset | PASS | `a2_m4_sheet.png`–`a2_m4_sheet4.png`, `a2_m4_combined.png`, `a2_m4_reset.png`; `batch_a2_m4_test.dart`. |
| CR-40 | Mix chips filter each rail and persist for the session | PASS | `a2_m4_movies2.png`, `a2_m4_anime_movies.png`, `a2_m4_manga_manhwa.png`, `a2_m4_novel_light.png`; `batch_a2_m4_test.dart`. |
| CR-41 | Real streaming logos on Home, See All and provider pages | PASS | `a2_m5_02.png`–`a2_m5_06.png`, `_14`, `_15`, `_16`; `batch_a2_m5_test.dart`; optimizer self-test. |
| CR-42 | Companion gallery, free/locked states, roaming, settings | PASS | `a2_m6_06_senpai.png`, `_07_devmenu`, `_08_grant`, `_12_unlocked`, `_26`–`_28`, `_38`–`_47`, `_53`; `batch_a2_m6_test.dart`. |
| CR-43 | Every player/reader/app setting changes real behaviour | PASS / MANUAL | `a2_m7_13`–`a2_m7_25`; tests; file-picker playback/subtitles remain MANUAL per the whitelist. |
| CR-44 | Tokens balance, earn/cap, history, redeem, Premium, release read-only | PASS | `a2_m7_01`–`a2_m7_12`; `batch_a2_m7_test.dart`; release copy recorded in A3. |
| CR-45 | Profile-build performance targets and release comparison | PASS with two reported decode spikes | Final tables in `BATCH_A3_DEVICE_CHECKS.md`; `build_logs\a3_resume_perf_logcat2.txt`; `a3_rel_swipe.mp4`. |
| CR-46 | Home look and the previously unverified surfaces | PASS | `a2_m8_02`–`a2_m8_24` captures; `batch_a2_m8_test.dart`; `DESIGN_AUDIT.md` section 6. |

## Surfaces previously unverified

| Surface | Status | Evidence |
|---|---|---|
| S80 | PASS | `a2_m8_02_app_prefs_fixed.png`, `a2_m8_03_startup_sheet.png`; 360 dp assertions. |
| S84 | PASS | `a2_m8_06_local_export_s84.png`; Privacy Centre entry. |
| S74 Tokens | PASS | `a2_m7_02`–`a2_m7_12`; `batch_a2_m7_test.dart`. |
| S52 Streaming services | PASS | `a2_m5_05.png`, `a2_m8_19_streaming_services_fixed.png`; browsing-only line. |
| S91 Provider page | PASS | `a2_m5_06.png`, `a2_m8_21_provider_suffix.png`, `a2_m8_22_provider_filter_sheet.png`; A3 performance extra `s91`. |
| Language sheet | PASS | `a2_m8_24_language_sheet.png`. |
| Provider/filter sheets | PASS | `a2_m8_22_provider_filter_sheet.png`, `a2_m4_sheet*.png`. |
| Light theme | PASS | `a2_m8_07_home_light_fixed.png`, `a2_m5_14`/`_15`/`_16`. |
| Reset all | PASS | `a2_m8_17_reset_all_dialog.png`. |
| Profile lift | PASS | `a2_m8_14_profile_lift.png`; final A3 lift in `BATCH_A3_DEVICE_CHECKS.md`. |

## T-check regression subset

| T-check | Status | Evidence |
|---|---|---|
| T-01 device/install | PASS | `RZ8N824RNGF`, Android 12, 720 × 1600, 280 dpi; installs recorded per milestone. |
| T-02 cold start | PASS | `a2_m3_contact_x_launch.png`, `launch_x_final.mp4`, M/Dragon equivalents. |
| T-06 hero top/fade | PASS | `a2_m8_07_home_light_fixed.png`; hero height test (0.58). |
| T-07 rails/customise | PASS | Home rail captures in M4/M5; rail count test. |
| T-09 dock collapse | PASS | `a2_m8_27_dock_collapse_perf.png`; A3 dock windows 4.5 % / p90 15.72. |
| T-10 popup list | PASS | `a2_m4_*`, `a2_m6_*`; menu entries asserted by tests. |
| T-11 type switching | PASS | `a2_m4_movies2.png`, `a2_m4_anime_trending.png`, `a2_m4_manga_home.png`, `a2_m4_novel_home.png`. |
| T-14 My List isolation | PASS | `a2_m7_*` plus `batch_a2_m1_test.dart`; custom-list isolation tests. |
| T-16 profile | PASS | `a2_m8_14_profile_lift.png`; A3 `a3_profile_v2_*`. |
| T-20 settings | PASS | `a2_m7_18_reader_settings.png`, `a2_m7_19_app_prefs.png`, `a2_m8_02`. |
| T-21 landscape | MANUAL | Reader/player landscape needs a manual pass; orientation settings are tested. |
| T-22 profile performance | PASS | Final tables in `BATCH_A3_DEVICE_CHECKS.md`; `MOVEXA_FRAMES` logs. |
| T-23 release performance | PASS | Release PSS + `a3_rel_swipe.mp4`; A3 report. |
| T-24 stability | PARTIAL | No crash/ANR during the A3 pass; a full 24-check stability sweep was not repeated. |

## Performance summary

| Scenario | Before (Batch A) | After A3 | Target | Result |
|---|---|---|---|---|
| Home scroll | 43.4 % jank, p90 ≈ 35 ms | 3.3 % median, p90 14.16 | ≤ 15 %, p90 ≤ 25 | MET in 8/9 windows |
| My List scroll | 45.6 %, p90 ≈ 35 ms | 3.6 %, p90 13.93 | ≤ 15 %, p90 ≤ 25 | MET |
| Home route settle | 57.0 %, p90 ≈ 35 ms | 11.5 %, p90 17.83 | ≤ 15 %, p90 ≤ 25 | MET |
| Dock collapse | A2 M8 7.2–13.4 % | 4.5 % (max 8.5 %), p90 15.72 | ≤ 15 %, p90 ≤ 25 | MET |
| Search | not measured in A2 | 0.0 %, p90 9.85 | ≤ 15 %, p90 ≤ 25 | MET |
| Provider page | not measured in A2 | 3.2 %, p90 13.27 | ≤ 15 %, p90 ≤ 25 | MET |
| Senpai overlay | A2 M8 0.7–5.3 % | 4.3 % (max 5.0 %), p90 12.82 | ≤ 15 %, p90 ≤ 25 | MET |
| Title page | new | 5.2 %, p90 14.43 | ≤ 15 %, p90 ≤ 25 | MET |
| Profile + dance | new | 2.8 %, p90 15.09 | ≤ 15 %, p90 ≤ 25 | MET |

The 25.7 % Home decode window and the 25.3 % harsh-reversal stress window are
single-window misses; both are reported in `BATCH_A3_DEVICE_CHECKS.md`.

## MANUAL / not captured

- File pickers and picked-file playback/subtitles.
- Trailer audio output and YouTube playback quality.
- Reduce-motion system switch.
- Physical 360 dp and 1080 × 2256 profile sizes (widget checks only).
- Kids Mode end-to-end Home pass.

## Cleanup

`/sdcard/MOVEXA_TEST/` is removed after the A3 pass; captures and
`build_logs\` stay out of git.
