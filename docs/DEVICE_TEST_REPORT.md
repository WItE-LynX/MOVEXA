# Phase 4.1 Device Test Report

- **Build under test:** `Phase 4.1 | ef32c3e` (profile APK for T-01..T-22; arm64 release APK for T-23)
- **Device:** Samsung SM-A217F, Android 12, 720 x 1600, 280 dpi, 1.53 GB free at install
- **Connection:** USB adb, serial RZ8N824RNGF, authorised
- **Date:** 29-30 November 2026
- **Scope:** T-01..T-24 only. Measurement and report only; no code was changed and no fix was applied. Phase 5 was not started.

Capture root: `D:\MOVEXA\visual_ref\verify\` (not committed). Logs/metrics root: `D:\MOVEXA\app\build_logs\`.

## Result summary

| Status | Count |
|---|---|
| PASS | 22 |
| FAIL | 0 |
| BLOCKED | 2 (T-22, T-23 - frame-time metrics unavailable, see below) |
| MANUAL | 0 whole checks; T-18 has 2 MANUAL gallery-picker sub-checks |

The two BLOCKED checks are not app failures: on this device `dumpsys gfxinfo` reports **0 rendered frames for every MOVEXA run** because Flutter renders its SurfaceView outside HWUI. Jank %, p50/p90/p99 frame time and the release/profile jank comparison therefore cannot be produced with the whitelisted tools. PSS memory was measured for every scenario, and a clearly-labelled 60 Hz screen-record proxy is included for context only.

## Checks

| Check | Status | Evidence | Result |
|---|---|---|---|
| T-01 Device and install | PASS | `t01_about.png`; meminfo/logs | SM-A217F, Android 12, 720x1600, 280 dpi, 1.53 GB free; profile APK installed; About shows `Phase 4.1` and `2026-11-29 13:24 \| ef32c3e`. |
| T-02 Cold start | PASS | `t02_cold.mp4`, `t02_early_contact.jpg`, `t02_contact.jpg`; logcat `Displayed +2s54ms` | X-on-black splash with no white flash, X zoom visibly grows for ~1.6 s, then Who's watching; no login screen first. |
| T-03 Warm resume | PASS | `t03_resume.png` | HOME then reopen within 10 s returned to Profile with no animation and no Who's watching. |
| T-04 Who's watching | PASS | `t04_a.png`, `t04_b.png` | Backgrounds differ 7 s apart; top-half brightness falls smoothly to black with no visible step or line; You/Add then Login; no Kids Mode; avatar 196/720 = 27.2% of screen width. |
| T-05 Choose You | PASS | `t05_redo_whos_watching.png`, `t05_redo_after_you.png` | Choosing You opens Home. |
| T-06 Home hero | PASS | `t06_home.png`, `t06_top.png`, `t06_home2.png` | Hero starts at y=0 behind the status bar; fade ends at y=787 px = 0.492 of height (expected 0.50 +/- 0.03); wide, slightly zoomed artwork; X logo and quick tiles present (`t06_top.png`). Top bar was absent on first entry - see M1. |
| T-07 Home rails | PASS | `t07_rail_titles.txt`, `t07_customise.png` | 13 rails listed for Anime; Customise Home reachable from Settings. |
| T-08 Dock glass | PASS | `t08_dark.png`, `t08_bright.png`, `t08_flat2.png`, `t08_contact.jpg`, `t08_metrics.txt` | Glass On vs flat Off: pill edge 7.14 vs 10.44, band edge 3.67 vs 7.41, patch edge 2.94 vs 5.92, patch std 3.51 vs 6.69; content above dock pixel-identical (mean diff 0.372); bright artwork shows through the pill. |
| T-09 Dock collapse | PASS | `t09_expand_lo_4frames.jpg`, `t09_collapse_lo_4frames.jpg`, `ui_expanded*.xml`, `ui_collapsed*.xml` | Pill collapses into the hamburger after the hero and returns on scroll-up; hamburger bounds identical `[584,1386][669,1472]` before/after; 4 frames captured each direction. |
| T-10 Popup | PASS | `t10_popup.png`, `t19_popup_kids.png` | Exactly Anime, Movies & Series, Manga, Novels, Senpai; 0 occurrences of Songs or Visuals. |
| T-11 Type switching | PASS | `t11_anime_top.png`, `t11_movieTv_top.png`, `t11_manga_top.png`, `t11_novel_top.png`, `t11_persist.png` | Each type shows only its own titles (6/6/6/5 seen, none foreign); Novels survived force-stop and relaunch. |
| T-12 Search scoping | PASS | `t12_anime_none.png`, `t12_all_types.png` | Anime-scoped "Midnight Transit" returned No results; All types returned the Movies & Series grouped result. |
| T-13 Genres | PASS | `t13_anime.png`, `t13_movies.png`, `t13_manga.png`, `t13_novels.png` | 2 columns; tile art is distinct for all four types. |
| T-14 My List | PASS | `t14_anime.png`, `t14_movies_watching.png`, `t14_anime_all.png`, `t14_anime_picks.png`, `gh_two_lists.png` | Opens on the active Home type; type pill, status chips and sort work; Anime Watching save is absent under Movies Watching and present under All; custom "Anime Picks" appears only in Anime/save sheet. |
| T-15 Save sheet | PASS | `nk_sheet.png`, `gh_two_lists.png`, `nk_zero.png`, `nk_removed_detail.png`, `nk_removed_list.png` | Checkboxes, save to two lists at once, saved state on card/detail, clearing all boxes removes the title. |
| T-16 Profile tab | PASS | `t16_profile.png`, `t16_menu.png` | Banner 790/1600 = 49.4% of height; name pill + chevron; menu has App settings, TV pairing, Premium; avatar, name, bio and stats 8/4/2 match the library state. |
| T-17 Who's watching from Profile | PASS | `t17_whos.png`, `t17_after_you.png`, `t17_back.png` | Profile pill opens Who's watching; You returns to Profile; BACK cancels. |
| T-18 Edit profile | PASS (2 pickers MANUAL) | `t18_edit.png`, `t18_25b.png`, `t18_kids.png`, `t18_discarded.png` | Counters 3/24 and 8/160; 25th character blocked at 24/24; Save enabled only after a change; Kids Mode switch and helper present. Photo/banner gallery pickers were not operated (MANUAL by instruction). |
| T-19 Kids Mode | PASS | `t19_kids_on_profile.png`, `t19_kids_on_home_movies.png`, `t19_kids_on_search_none.png`, `t19_kids_off_profile.png`, `t19_kids_off_home_movies.png`, `t19_kids_off_search_found.png` | ON: badge shown, stats 6/3/2, Home Movies rails omit Midnight Transit, search returns No results. OFF: Midnight Transit returns in both rails and search. |
| T-20 Settings | PASS | `t20_settings.png`, `t20_appearance2.png`, `t20_appearance3.png`, `t20_blue.png`, `t20_persist.png`, `t20_reverted.png` | Settings only from Profile menu; Appearance has Performance mode, glass intensity, animation style, accent, reduce motion, rotating background; Blue/AMOLED + blue accent persisted after restart; restored to Violet/Dark. |
| T-21 Landscape | PASS (layout defects M2/M3) | `t21_trailer_land.png`, `t21_manga_reader.png`, `t21_novel_reader.png`, `t21_*_back.png`, `t21_home_portrait.png`, `t21_mylist_portrait.png`, `t21_profile_portrait.png` | Trailer and both readers opened at 1600x720 and returned to 720x1600; Home, My List and Profile stayed portrait. Manga top bar overlaps content; novel bottom controls overlap body text. |
| T-22 Performance, profile APK | BLOCKED | `build_logs\t22\*_gfx.txt` (30 files), `*_mem.txt`; `t22_*.mp4`, `t22p_*.mp4` | All 30 T-22 gfxinfo dumps: `Total frames rendered: 0`; jank % and p50/p90/p99 frame time unavailable. PSS collected 3x per scenario; supplementary screen-record proxy shows no consistent gain with Performance mode On. |
| T-23 Performance, release APK | BLOCKED | `t23_launch.png`, `t23_home_state.png`, `t23_mylist_all.png`; `build_logs\t23\*`; `t23_home.mp4`, `t23_mylist.mp4` | `install -r` Success over the profile build (same debug signing; logcat `debugBuild: false`). Home 130.9 -> 112.8 MiB, My List 132.9 -> 111.4 MiB; frame-time metrics still BLOCKED (gfxinfo 0 frames). |
| T-24 Stability | PASS | `t24_meminfo_start.txt`, `t24_meminfo_end.txt`, `t24_logcat_start.txt`, `t24_logcat_profile_17602.txt`, `t24_logcat_end.txt` | 0 crashes, 0 ANRs, 0 uncaught exceptions, 0 repeated warnings in the retained process logs. PSS 135.7 MiB start -> 108.5 MiB end after the release swap; last profile value 138.6 MiB (+2.9 MiB). |

## T-22 metrics - profile APK (jank columns BLOCKED)

`gfxinfo` was reset before every run and read after it. Every dump returned `Total frames rendered: 0`, `Janky frames: 0`, and a placeholder `4950ms` percentile, so no valid jank/frame-time row exists. PSS is the process `TOTAL PSS` in KB divided by 1024. Values are MiB.

| Scenario | PSS run 1 | PSS run 2 | PSS run 3 | Median PSS | Janky frames | p50 / p90 / p99 |
|---|---:|---:|---:|---:|---|---|
| Home scroll | 130.9 | 129.7 | 132.2 | **130.9** | BLOCKED | BLOCKED |
| Home -> detail -> back | 135.0 | 133.7 | 133.2 | **133.7** | BLOCKED | BLOCKED |
| My List scroll (All, 8 titles) | 129.1 | 132.9 | 133.3 | **132.9** | BLOCKED | BLOCKED |
| Profile scroll | 139.7 | 144.0 | 146.8 | **144.0** | BLOCKED | BLOCKED |
| Dock collapse + expand | 136.9 | 136.6 | 136.6 | **136.6** | BLOCKED | BLOCKED |
| Who's watching idle 20 s | 132.7 | 130.4 | 132.7 | **132.7** | BLOCKED | BLOCKED |

Notes:
- **Profile scroll could not be executed:** the Profile tab content fits the 720x1600 viewport, so three swipes produced no scroll (screen-record has no motion; before/after screenshots identical). The PSS above is the at-rest Profile value.
- **My List (Anime) default had only 2 titles and did not scroll**; the scroll run was repeated on the All type with 8 saved titles. The initial Anime PSS (134.4 MiB median) is not used for comparison.

### T-22 supplementary screen-record proxy (not a substitute for gfxinfo)

Method: 360x800 `screenrecord` at 60 Hz timestamps, unique frames only. Pairs with visual change >= 0.7/255 and interval <= 100 ms are counted as motion. `>25 ms` means the screen did not advance for at least two refresh periods during motion. It is indicative only: the recorder itself can drop frames under load, which is why this is not used as the acceptance number.

| Scenario | Motion pairs | p50 (ms) | p90 (ms) | p99 (ms) | Max (ms) | >25 ms | >40 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| Home scroll | 155 | 16.7 | 21.8 | 66.5 | 99.9 | 7.7% | 1.9% |
| Home -> detail -> back | 34 | 17.2 | 33.6 | 70.3 | 82.8 | 23.5% | 5.9% |
| My List scroll (All) | 83 | 16.7 | 19.2 | 30.8 | 32.6 | 9.6% | 0.0% |
| Dock collapse + expand | 121 | 17.0 | 32.6 | 50.2 | 51.0 | 13.2% | 3.3% |
| Who's watching idle 20 s | 29 | 16.7 | 18.0 | 19.1 | 19.3 | 0.0% | 0.0% |
| Profile scroll | - | - | - | - | - | - | - |

Worst three by proxy p99: detail transition (70.3 ms), Home scroll (66.5 ms), dock (50.2 ms). These three were repeated with Performance mode On.

### T-22 Performance mode On vs baseline

| Scenario | Baseline PSS (MiB) | Perf On PSS (MiB) | Delta | Baseline p99 (proxy) | Perf On p99 (proxy) | Delta |
|---|---:|---:|---:|---:|---:|---:|
| Home scroll | 130.9 | 132.2 | +1.3 | 66.5 ms | 66.3 ms | -0.2 ms |
| Home -> detail -> back | 133.7 | 136.7 | +3.0 | 70.3 ms | 62.8 ms | -7.5 ms |
| Dock collapse + expand | 136.6 | 137.8 | +1.2 | 50.2 ms | 50.5 ms | +0.3 ms |

Performance mode On did not produce a consistent, measurable improvement. The proxy is mixed (one lower, two flat), the `>25 ms` share is mixed (Home 7.7% -> 12.8%, detail 23.5% -> 23.3%, dock 13.2% -> 7.4%), and PSS is 1-3 MiB higher. Because gfxinfo is unavailable, this cannot be called a regression either; CR-22's on-device before/after remains unverified. Performance mode was restored to Auto afterwards (`t22_perf_auto_restore.png`).

## T-23 metrics - release APK

`adb install -r app-arm64-v8a-release.apk` returned **Success** over the profile install; the process log shows `debugBuild: false`. Tests repeated on the same library state after tapping You at Who's watching.

| Scenario | Profile median PSS | Release median PSS | Delta | Profile p99 (proxy) | Release p99 (proxy) | Delta |
|---|---:|---:|---:|---:|---:|---:|
| Home scroll | 130.9 MiB | **112.8 MiB** | -18.1 MiB (-13.8%) | 66.5 ms | 43.5 ms | -23.0 ms |
| My List scroll (All) | 132.9 MiB | **111.4 MiB** | -21.5 MiB (-16.2%) | 30.8 ms | 27.8 ms | -3.0 ms |

Release run PSS: Home 112.1 / 112.8 / 115.4 MiB; My List 115.7 / 111.4 / 110.1 MiB.
Swap PSS fell from about 42-46 MiB (profile) to about 0.2-0.3 MiB (release), consistent with the profile build carrying the VM service. The release improvement in the proxy p99 is consistent with AOT, but a valid jank comparison still needs a working frame-timing source.

## Contact sheets

All under `D:\MOVEXA\visual_ref\verify\`:

- `t02_early_contact.jpg` - cold start, early splash zoom frames
- `t02_contact.jpg` - cold start, 12-frame sequence
- `t08_contact.jpg` - dock over dark artwork, bright artwork, and flat tint
- `t09_expand_lo_4frames.jpg` - dock expand, 4 frames
- `t09_collapse_lo_4frames.jpg` - dock collapse, 4 frames
- `t09_expand_all.jpg` / `t09_collapse_all.jpg` - full 4-frame strips at 720 width
- `t09_expand_lo_sheet.jpg` / `t09_collapse_lo_sheet.jpg` - low-resolution full contact sheets

## Items that do not match acceptance, with suggested fixes (not applied)

### M1 - Home top bar can be missing at scroll offset 0 after a tab switch

Evidence: `t06_home.png` and `t22_perf_home_state.png` show Home at the top with no X logo, download, notifications or search; `t06_top.png` shows them after a scroll-up. Fresh launch (`t23_home_state.png`) shows them correctly, so this is a state-sync issue, not a layout one.

Cause: `_topBarVisible` is only recomputed from `ScrollUpdateNotification`. The Home tab is kept alive; returning to it at offset 0 does not emit a scroll update, so a previously hidden bar stays hidden.

Suggested fix: when the Home tab becomes selected/visible (or when the shell rebuilds it at offset 0), call the existing `scrollToTop()` or set `_topBarVisible = true`; alternatively derive visibility from the scroll offset as well as the delta. Add a widget test: go Profile -> Home, assert the `home-top-bar` opacity is 1 at offset 0.

### M2 - Manga reader: top bar overlaps the title and back arrow

Evidence: `t21_manga_reader.png` (1600x720).

Suggested fix: give the reader top bar a fixed, safe-area-aware height and lay the page content below it instead of behind it; add the top inset to the reader's scroll padding. Verify at 1600x720 with a long chapter title.

### M3 - Novel reader: bottom font/theme controls overlap body text

Evidence: `t21_novel_reader.png` (1600x720).

Suggested fix: reserve a bottom inset equal to the control bar height for the reading surface (or move the controls into a modal sheet), and include `MediaQuery.viewPadding.bottom` plus the bar height in the scroll padding. Verify the last paragraphs remain readable without scrolling under the controls.

### M4 - CR-22 performance mode is not verifiable on device

Evidence: all 36 `gfxinfo` dumps across T-22/T-23 report 0 frames; Performance mode On produced no consistent proxy gain and +1.2 to +3.0 MiB PSS.

Suggested fix (testability, not a UI fix): add an opt-in profile-only frame-timing export using `SchedulerBinding.addTimingsCallback`, written to a debug screen or a file that adb can pull, so jank % and p50/p90/p99 can be measured without HWUI. Re-run T-22/T-23 with it. If a real gain is still absent, consider disabling hero Ken Burns and the dock blur in Auto on devices with 4 GB RAM or less.

### M5 - Test-protocol gaps (no app change required)

- Profile cannot scroll at 720x1600 because its content fits the viewport; the T-22 "Profile scroll" scenario is therefore N/A. Use Profile idle, or a shorter viewport, in the next protocol.
- The default My List type (Anime) has only 2 titles and cannot scroll; T-22/T-23 used the All type (8 titles) for the scroll scenario. Record the selected chip in future runs.

## Limitations

- `dumpsys gfxinfo` cannot see Flutter/SurfaceView frames on this device. This affects T-22 and T-23 only; T-24 is unaffected.
- Screen-record proxy clips are 360x800 and the encoder can itself drop frames during fast motion, so proxy percentages are comparative, not absolute.
- `logcat -d` is a ring buffer. The retained MOVEXA process logs cover PID 17602 (profile, from 14:30 device time) and PID 31014 (release, from 16:42); earlier phases and PIDs from earlier force-stops had already rotated out. No crash or ANR entry appears in the retained main-buffer logs.
- The T-24 start PSS (138,909 KB) was taken after T-19 / before T-22; the end PSS (111,058 KB) is from the release build after T-23. The last profile value before the swap was 141,924 KB. The end-to-start delta therefore mixes the APK swap; the like-for-like profile delta is +3.0 MiB.
- Captures and `build_logs` were not committed. Only this report is committed.
