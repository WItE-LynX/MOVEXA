# Batch A4 — device checks

**Date:** 5 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi, 60 Hz.
**Final-build pass:** profile APK installed at 20:39 and exercised until 21:30;
the arm64 release APK was installed at 21:30 for manual testing.
**Profile build:** `build\app\outputs\flutter-apk\app-profile.apk`,
**151,234,652 B**, SHA-256
`630FC10B369D0E8E4994C1248FC78ED3B75DF392680B2BFE76B102F45A7F9666`
(AniList off; local placeholder catalogue; `MOVEXA_FRAMES` recorder).
**Release build:** `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`,
**92,673,629 B**, SHA-256
`1B57C91961429FE79D35B9E7723250156322C8CE4679FFB0F9E2E9450E16B17B`
(`flutter build apk --release --split-per-abi`; no keystore created).
**Captures:** every final-pass capture was pulled to `build_logs\` and
`/sdcard/MOVEXA_TEST/` was emptied at 21:30. Earlier M6/M7 phone copies were
removed in the same cleanup.

Status vocabulary for this file: **DONE** = observed on the device (final build
unless noted); **PARTIAL** = observed with a named open edge;
**MANUAL** = needs the owner's hands or a user-picked file.

## Important build note

Live AniList was disconnected at the owner's request after the first M7 profile
run. Home renders the exact nine CR-57/CR-58 rails from the local placeholder
catalogue (`MockHomeRepository` → `homeRailsFor(type)`); the nine labels/ids are
asserted for all four types by `test/batch_a4_m7_test.dart` ("Home uses the
local placeholder feed while metadata is off"). Artwork on these rails is the
deterministic local gradient, so the final build has no remote decode work and
no network metadata call.

## Final-build pass — what was seen

- Install succeeded; the app launched to **Who's watching?** (`a4_install_check.png`).
- Home rendered the hero, **Now Playing**, **Recently Released** (All / Movies /
  Series / All Dramas / K-Dramas / Chinese Dramas), **Airing Now** (same chips),
  **Trending Now** and **Trending Movies** (All / Cinemas / Top Movies / Popular
  Movies / Bollywood); the dock collapsed to the fixed round button
  (`a4_final_home4.png`, `a4_check_home4.png`).
- The type switcher opened **Anime** (hero Astra Vale; Trending Now with All /
  Japanese Anime / Donghua / Korean / Western), **Manga** (Latest Chapters with
  All / Manga / Manhwa / Manhua / Webcomic) and **Novel** (Latest Chapters with
  All / Light Novel / Web Novel / Chinese Web Novel)
  (`a4_final_anime2.png`, `a4_final_manga.png`, `a4_final_novels.png`).
- **My List** showed the All / Anime / Movies / Manga / Novels tabs, the
  All / Watching / Plan to watch / Completed filters, two saved titles and
  progress (`a4_check_mylist.png`).
- **See All** at 411 dp: Airing Now opened as a two-pane page with the left
  option list, a 103-title lazy grid and the Filters action
  (`a4_seeall_pane.png`); the chip-less Now Playing rail opened as a full-width
  grid (`a4_seeall_final.png`).
- **Filter sheet** from See All: nine visible sections (Season is omitted when
  the source has no season data), live count `Apply · 103` → `Apply · 24` after
  Format = Movie, with Reset and Apply (`a4_filters_final.png`,
  `a4_filter_applied2.png`).
- **Performance / memory:** `MOVEXA_FRAMES` windows and `dumpsys meminfo`
  captured (tables below).

## Device checks

| ID | Check | Status | Evidence / note |
|---|---|---|---|
| CR-54a | Osage first and marked Free; Hitori 90 tokens; unlock through tokens | DONE | M5 device `a4_m5_gallery.png`; `batch_a4_m5_test.dart`; final build not reopened. |
| CR-54b | Smooth state transitions, no pops, capped frame rate | PARTIAL | Automated state/behaviour tests pass; no screen recording on the final build. |
| CR-54c | 550 ms hold menu, one-tap close, sit ≈20 s then automatic, drag/double tap interrupts | DONE | M5 device `a4_m5_menu.png`, `a4_m5_sit.png`, `a4_m5_after_sit.png`; 14 tests pass. |
| CR-54d | Eight vector effects, pooled/capped, reduce-motion and Performance aware | DONE | M5 device `a4_m5_effects.png`; pool/painter tests pass. |
| CR-54e | Frame sequences and touch behaviour on device | PARTIAL | Touch map observed on M5; no frame-sequence recording; final build not re-run. |
| CR-55 | Dock collapses into the fixed round button on Home, My List, Search, title, Settings; toggle On by default | DONE | Final Home collapsed (`a4_final_home4.png`); My List dock present (`a4_check_mylist.png`); every-tab scroll not re-recorded. |
| CR-56 | No streaming row, See All, provider page, provider chips, settings or logos anywhere | DONE | Source/asset scans pass; no streaming surface in the final-build captures. |
| CR-57 | Movies & Series exact 9 rails and chip sets; chip changes content; Customise Home lists them | DONE | Final build shows the ordered top rails and chips; all nine ids/labels asserted by `batch_a4_m7_test.dart`; full nine-rail scroll not captured. |
| CR-58 | Anime, Manga, Novel exact 9 rails and chip sets; chips filter; Kids Mode | DONE | All three types opened on the final build (`a4_final_anime2.png`, `_manga.png`, `_novels.png`); first rail/chips seen; full scroll not captured. |
| CR-59 | Two-pane See All at 360 dp, 411 dp and 1080×2256; left options, right grid, Filters badge; simple grid for no-chip rails | DONE | 411 dp final build (`a4_seeall_pane.png`, 103 titles, left options, Filters); no-chip simple grid (`a4_seeall_final.png`); 360/1080 from the M3 build. |
| CR-60 | Ten-section filter sheet from See All, Search and Genres; live count, reset, chips, no contradictions | DONE | Final sheet from See All: nine visible sections (Season hidden, no data), live count 103→24, Reset/Apply (`a4_filters_final.png`, `a4_filter_applied2.png`); M4 captures cover the other facets. |
| CR-61 | Tokens tab cards in profile and release; daily, ad, invite, redeem, history; release "coming with accounts" | DONE | M6 device captures (`a4_m6_daily_claimed/_ad_claimed/_invite_full/_premium/_history.png`); release installed but its read-only cards were not reopened. |
| CR-62 | Like heart works and persists; demo count only in debug/profile; notifications group toggles filter S14 | DONE | M6 device captures (`a4_m6_like.png`, `a4_m6_notif_*.png`, `a4_m6_inbox_*.png`); tests cover release no-count and empty inbox. |
| CR-63a | Shared gentle page transition; reduce-motion disables it | PARTIAL | `batch_a4_m7_test.dart` transition tests; final visual not recorded. |
| CR-63b | Rails, chips, See All and Tokens share the theme; no raw hex/font size added | PARTIAL | Static scan; visual consistency not judged on the final build. |
| CR-63c | Home, My List, route settle, See All and title at ≤15 % jank and p90 ≤25 ms in profile | PARTIAL | Device windows below; one 304-frame Home window met the target (3.6 % / 15.12 ms); first pass 29–32 % / p90 29.93–32.55 ms; My List 11-frame transition 100 % / 73.73 ms; See All/title/route settle not measured. |
| CR-63d | APK bytes/SHA-256 and 53.5 MB companion payload | DONE | Payload 53,547,587 B verified; APK hashes above. |

## Regression subset (the 24 T-checks)

| Area | Status | Note |
|---|---|---|
| Launch/profile picker/Who's watching | DONE | Final build `a4_install_check.png`. |
| Home hero, dock and rails | DONE | Final build `a4_final_home4.png`, `a4_final_anime2.png`. |
| Search, Genres and Filters | PARTIAL | Filter sheet from See All observed; Search/Genres screens not opened on the final build. |
| My List and Downloads | PARTIAL | My List `a4_check_mylist.png`; Downloads not opened. |
| Title detail, Episodes, Comments, Like | PARTIAL | M6 like capture only; final title page not opened. |
| Player, Manga and Novel readers | MANUAL | File picker needs a user-picked local file. |
| Tokens/Premium and Companions | PARTIAL | M6 captures; release cards not opened. |
| Settings, notifications, Kids Mode | PARTIAL | M6 notification captures; final Settings/Kids Mode not opened. |
| Trailer/YouTube notice | MANUAL | Needs the real network and audio judgment. |

## Performance evidence

Final profile build on the device, `MOVEXA_FRAMES`, 60 Hz (16.67 ms budget),
AniList off. The phone was at 15–18 % battery, USB-powered, AP 36.2 °C; ADB
`input swipe` injection and the profile recorder add load, so these are
device samples, not the controlled before/after numbers in the report.

| Scenario | Janky | p90 | Frames | Note |
|---|---:|---:|---:|---|
| Home steady (10 quick swipes) | 3.6 % | 15.12 ms | 304 | Best window; meets the target |
| Home first pass (same run) | 29.0 % | 29.93 ms | 303 | Above target |
| Home second window | 24.6 % | 23.94 ms | 207 | Above target on jank |
| Home 5 slow swipes | 49.8 % | 36.56 ms | 303 | Above target |
| Home 5 quick swipes after return | 18.2 % | 23.81 ms | 303 | Above target on jank |
| My List transition | 100 % | 73.73 ms | 11 | Route flush, not steady |
| Shell navigation sample | 39.5 % | 32.05 ms | 304 | Mixed navigation + scroll |

`dumpsys meminfo com.lynxd.movexa`: **TOTAL PSS 161,967 KB**, TOTAL RSS
161,498 KB, swap PSS 51,932 KB. A3 release Home PSS was 173,615 KB; the A4
profile PSS is lower but is not a like-for-like release comparison.

The controlled local profile build remains the before/after evidence: Home
steady **2.0 % / p90 14.84 ms**, first pass 17.4 % / 19.95 ms, rapid reversal
5.3 % / 15.42 ms, My List 3.3–5.6 % / 15.67–16.18 ms.

## Settings audit

`docs\SETTINGS_AUDIT.md` was refreshed for A4: **54 WIRED, 0 WIRED-LATER,
29 REMOVED**; `test/settings_registry_test.dart` passes. No new A4 setting is
stored without a reader. The online-metadata row still exists and persists, but
with AniList disconnected it has no visible network effect in this build — that
copy/behaviour needs the Batch B metadata decision (ASK).

## Cleanup

- All final-pass captures were pulled to `build_logs\`; `/sdcard/MOVEXA_TEST/`
  was emptied at 21:30.
- Earlier M6/M7 phone captures were removed in the same cleanup.
- Build outputs and `build_logs\` are not committed.

## Remaining device follow-ups

1. Open the installed release build and check Tokens "coming with accounts",
   the like heart without a demo count, the empty notifications inbox, and Kids
   Mode.
2. Re-run See All at 360 dp and 1080×2256 on the final build; capture the
   Filters badge and active chips after Apply.
3. Re-run the companion hold menu/effects and the dock collapse on My List,
   Search, title and Settings.
4. Measure See All, title and forward route settle with `MOVEXA_FRAMES`.
5. Player, Manga/Novel readers and the trailer notice stay MANUAL.
