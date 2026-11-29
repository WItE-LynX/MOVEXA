# MOVEXA Phase 4 report — merged visual and library rework

**Status:** complete. STOP before Phase 5.
**Date:** 29 November 2026.
**Work copy:** `D:\MOVEXA\app`.
**Spec:** `D:\MOVEXA\SPEC_V2` (M6 commit `c5162be`).
**Plan:** `docs/PHASE4_DECISIONS.md` (P4-D01–D50), `SPEC_V2\07_PHASE_PLAN_V2.md` §6.
**Change requests:** `SPEC_V2\12_CHANGE_REQUESTS.md` (CR-01–CR-14).
**Build stamp:** `2026-11-29 09:17` (shown on About; phase `Phase 4`).

---

## 1. Result at a glance

| Gate | Result |
|---|---|
| `flutter pub get` | Green (run by analyze, test and build). |
| `flutter analyze` | **0 issues**. |
| `flutter test` | **101 passed, 0 failed**. |
| `flutter build apk --debug` | Green (123 s Gradle task). |
| APK | `build\app\outputs\flutter-apk\app-debug.apk` |
| APK bytes | **185,087,626** |
| APK LastWriteTime | **2026-11-29 09:20:11** |
| APK SHA-256 | **AB5229A66D0023E1BDFE0B048C6330CAA6A8187C98D9342D87EFC7D86288911E** |
| Build-stamp freshness | `2026-11-29 09:17` and `Phase 4` found inside `assets/flutter_assets/kernel_blob.bin`. |
| Growth vs Phase 3 | **+3,957 bytes** (+0.0021%) from `185,083,669`. |
| Visual capture (R7) | Not available: `adb devices` lists no device. |
| Network / secrets / Firebase / keystore | None added. |

The byte length is almost identical to Phase 3 because the debug kernel dominates
the APK; freshness is proven by the SHA-256, LastWriteTime and embedded stamp.

---

## 2. Change-request status

| CR | Scope | Status | Evidence |
|---|---|---|---|
| CR-01 | Launch X zoom into itself, 1600 ms, fade under reduce motion, skip warm resume | **DONE** | `splash_screen.dart`; `startup_test.dart` (zoom, fade, toggle, warm resume). |
| CR-02 | No login gate before S37; top-half picture to pure black; You + Add; Login below; no Kids Mode; larger type | **DONE** | `profile_picker_screen.dart`; `profile_picker_test.dart`. |
| CR-03 | Home hero from top behind status bar, 50% height, full-bleed, top/bottom fade, tiles below | **DONE** | `hero_carousel.dart`, `home_screen.dart`; `phase4_m2_test.dart`. |
| CR-04 | 12+ configurable rails per type; Customise Home show/hide and reorder | **DONE** | 13 rails/type in `rail_catalogue.dart`; `docs/RAIL_CATALOGUE.md`; `phase4_m2_test.dart`. |
| CR-05 | Genres, 2-column image tiles, per-type original art sets | **DONE** | `genres_screen.dart`; `AppColors.genreArtSets`; `phase4_m2_test.dart`. |
| CR-06 | Supplied X icon for adaptive launcher, splash/launch and Home top-left | **DONE** | `assets/branding/logo.png`; all mipmap densities + monochrome; `phase4_m7_test.dart`. |
| CR-07 | Real glass dock/hamburger, 12–15% larger, collapse into fixed hamburger, correct inset | **DONE** | `shell_dock.dart`, `root_shell.dart`; `phase4_m3_test.dart`. |
| CR-08 | Senpai at bottom of hamburger; shell with 1 free + 3 locked cards; full companion spec | **DONE** (shell + spec) | `senpai_screen.dart`, `section_switcher.dart`; `S88_Senpai.md`; `phase4_m3_test.dart`. |
| CR-09 | My List pill/type/status/custom lists/grid, schema migration, tests | **DONE** | `my_list_screen.dart`, `library_models.dart`, `app_settings.dart`; `phase4_m4_test.dart`. |
| CR-10 | Multi-list save sheet, checkbox, check animation, saved state | **DONE** | `save_to_list_sheet.dart`; `phase4_m4_test.dart`. |
| CR-11 | Sources spec only; most audio/dub/language/subtitle; origin decision; no provider code | **DONE** (spec only) | `SPEC_V2\13_AUTO_SOURCE_RESOLUTION.md`; `S16_Sources.md`; `phase4_m7_test.dart`. |
| CR-12 | Fullscreen landscape for player and readers only; restore portrait; tests | **DONE** | `fullscreen_landscape.dart`, `main.dart`, trailer + both readers; `phase4_m5_test.dart`. |
| CR-13 | Parallax, shimmer, shared element, spring press, haptics, gradients, Appearance toggles | **DONE** | `hero_carousel.dart`, `skeleton`, `press_scale.dart`, `appearance_screen.dart`; `phase4_m3_test.dart`. |
| CR-14 | Rotating user backgrounds, random no-repeat, 5 s, 700 ms crossfade, Ken Burns, pause, budget, tests | **DONE** | `rotating_background.dart`, `profile_backgrounds.dart`, 20 bundled pictures; `profile_background_test.dart`, `profile_picker_test.dart`. |

No Phase 5 work was started.

---

## 3. What changed by milestone

| Milestone | Delivered | Key files |
|---|---|---|
| M0 | Decisions lock, CR register, Zangetsu priority decisions, Senpai/Save sheet stubs, Songs/Visuals removal, Phase 4 re-scope | `SPEC_V2\00_DECISIONS_LOCKED.md`, `11_ZANGETSU_PRIORITY_DECISIONS.md`, `12_CHANGE_REQUESTS.md`, `07_PHASE_PLAN_V2.md` |
| M1 | X brand mark, launch zoom, S37 rework, rotating backgrounds | `splash_screen.dart`, `brand_mark.dart`, `profile_picker_screen.dart`, `rotating_background.dart`, `profile_backgrounds.dart`, Android mipmaps, `assets/branding/logo.png`, 20 profile JPEGs |
| M2 | 50% hero, per-type rail catalogue, Customise Home, genre art | `hero_carousel.dart`, `rail_catalogue.dart`, `mock_home_repository.dart`, `customise_home_screen.dart`, `genres_screen.dart`, `docs/RAIL_CATALOGUE.md` |
| M3 | Glass dock/collapse, icon-only labels, Senpai shell, parallax/shimmer/Hero/press/haptics, Appearance controls | `shell_dock.dart`, `root_shell.dart`, `section_switcher.dart`, `senpai_screen.dart`, `press_scale.dart`, `appearance_screen.dart` |
| M4 | Schema 2 library, My List rework, custom lists, six sorts, multi-list save sheet | `library_models.dart`, `app_settings.dart`, `my_list_screen.dart`, `save_to_list_sheet.dart`, `list_dialogs.dart`, `recycle_bin_screen.dart`, `title_detail_screen.dart` |
| M5 | Landscape wrapper, portrait lock, trailer/reader integration | `fullscreen_landscape.dart`, `main.dart`, `trailer_screen.dart`, `manga_reader_screen.dart`, `novel_reader_screen.dart` |
| M6 | Auto-source spec, full Senpai spec, spec reconciliation | `SPEC_V2\13_AUTO_SOURCE_RESOLUTION.md`, `S88_Senpai.md`, S01/S04/S05/S07/S14/S15/S16/S29/S37/S41/S43/S74/S87, `06_OPEN_QUESTIONS.md`, `00_README.md` |
| M7 | Verification, token cleanup, CR-06/CR-11 tests, APK, this report | `app_theme.dart`, `genres_screen.dart`, `profile_picker_screen.dart`, `rotating_background.dart`, `route_stub_screen.dart`, `build_info.dart`, `phase4_m7_test.dart` |

Across the phase: **102 files changed, +6,431 / −1,376 lines** (before the M7
commit), plus 20 user-provided background pictures and the brand icon.

---

## 4. Visual-reference coverage

| Screen | Frames used | Result |
|---|---|---|
| S01 Splash | U-0205–U-0206, U-0361 | Brand surface; launch zoom is a user instruction, not a frame. |
| S37 Who's watching | U-0134 | Title at ~40%, two large round tiles, Add/Manage, picture-to-black fade. |
| S04 Home | U-0001–U-0004, U-0017–U-0018, U-0097–U-0103, U-0110–U-0111 | 50% hero, fades, quick tiles, rails, dock. |
| S10 Genres | U-0091–U-0092, U-0112, U-0119, U-0227 | Two-column image tiles. |
| S06 My List | U-0124, U-0273 | Top pill, type tabs, status chips, grid. |
| S43 Navigation | U-0367–U-0369 | Glass material and preview. |
| S41 Appearance | U-0205–U-0206, U-0361 | Settings rows; animation controls follow the user brief. |
| S16 Sources | U-0150–U-0170 (partial) | Placeholder only; no provider UI. |

**No visual reference:** S02, S30, S34, S35, S83, S88, S89. **Partial:** S13,
S36, S37, S54. These follow the spec and kit; no reference artwork was copied.

---

## 5. Deviations and interpretations

1. **You = guest profile.** CR-02 names one normal profile "You"; no account is
   created and Login is gated with "Not configured". Guests continue.
2. **Dock collapse.** Only the pill collapses into the **fixed** hamburger;
   the hamburger never moves. The inset stays 124 dp in both states (Q-105).
3. **All chip.** All shows default-list titles across all four types; custom
   lists never merge into All and never cross type tabs (Q-104).
4. **Manga/Novel verbs.** Reading and Plan to read are used; the wording is
   still Q-102 (ASK).
5. **On hold.** Kept as a legacy default list in the save sheet but not shown
   as a My List status chip, so schema-1 data is not lost.
6. **CR-11.** Spec only. Sources stays an inert placeholder; Q-103 is
   NEEDS-USER-DECISION. No provider, scraper or network code exists.
7. **CR-12.** Landscape is applied to S30 Trailer (the only Phase 4 player
   surface) and S34/S35. The real S31/S62 player is Phase 9 and will reuse the
   wrapper.
8. **CR-14 budget.** The user folder has 30 pictures, not 29. The 20 largest by
   pixel area were bundled (4.3 MB); the other 10 are listed, not deleted.
9. **Genres.** Four original gradient art sets per content type; the `colors`
   override is the drop-in point for owned art later.

---

## 6. Decisions

All P4-D01–P4-D50 are in `docs/PHASE4_DECISIONS.md`. The M6/M7 additions:

- **P4-D41–D42:** CR-11 is a deferred spec; source origin stays Q-103 with the
  licensed/user-provided recommendation.
- **P4-D43–D44:** full Senpai spec; Senpai is shell-only in v1, never over the
  player or readers, and static under reduce motion.
- **P4-D45–D46:** four content types only; question register recounted to 110.
- **P4-D47:** all raw hex colours now live in `AppColors`; zero outside the
  theme file.
- **P4-D48:** CR-06 and CR-11 guards added; suite is 101 tests.
- **P4-D49–D50:** Phase 4 stamp; no adb capture.

Locked decisions used: D-TOK-32 (landscape player/readers), D-TOK-33
(icon-only dock), D-TOK-34 (2-column genres), D-TOK-35 (kit hero), D-TOK-36
(text/provider chips), D-TOK-38 (four tabs + hamburger), D-TOK-41 (Senpai),
D-TOK-42 (source resolution spec only).

---

## 7. Verification scans

| Scan | Result |
|---|---|
| Secrets (`api_key`, secret, password, bearer, private key) | **No real secret in `lib`.** Only placeholder config, signing instructions and fictional copy. |
| Old identity (`Zangetsu`, `zangetsu`) | **No app code or UI use.** Only historical docs/spec references. |
| Firebase / google-services / Crashlytics | **None.** No dependency, file or import. |
| Keystores / `key.properties` / `google-services.json` | **None.** Only `android/key.properties.example`; release falls back to debug signing. |
| Network (`http`, `https`, Dio, HttpClient, WebSocket, socket) | **0 hits in `lib`.** |
| Raw hex outside `app_theme.dart` | **0.** Moved genre art and profile fallback colours into `AppColors`. |
| Literal `fontSize:` outside `app_theme.dart` | **0 literals.** 16 references use `AppSizes`/`AppText` or the user's reader font size. |
| Songs / Visuals | Removed from UI, routes, search, library, downloads, notifications and settings. Only removal comments remain. |
| Chat | No visible entry. The catalogued S72 stub is unreachable; chat is deferred by D-TOK-16. |
| Token / Premium UI | No balance, price, purchase or card field. Gate copy explains later phases only. |
| Comments / shared lists / deletion / export | Absent. |
| Provider / scraper / extension code | **None.** S15/S16–S22 remain route placeholders; no repository or network code. |
| Third-party art | **No new third-party images.** Content art is gradients/initials; provider logos are existing Phase 1 identification assets. |
| TODO / FIXME / HACK | **None.** |
| Raw frame pixels | **None.** All new sizes are kit tokens or `[DERIVED]` values logged in decisions. |

Deliberate exceptions:

- `INTERNET` remains inherited from the Flutter template; nothing uses it.
- Provider logos (AniList, MAL, Simkl, TMDB) are existing Phase 1 assets used
  only in service/tracker identification, not as content art or a logo grid.

---

## 8. Tests

`flutter test` → **101 passed, 0 failed**. Phase 4 coverage:

| Test file | Covers |
|---|---|
| `startup_test.dart` | CR-01 zoom, reduce-motion fade, launch toggle, warm-resume skip, CR-06 X mark. |
| `profile_picker_test.dart` | CR-02/CR-14 layout, no Kids Mode, You/Add/Login, fade stops. |
| `profile_background_test.dart` | CR-14 0/1/several pictures, no immediate repeat, corrupt skip, reduce motion, toggle, timer stop, fallback. |
| `phase4_m2_test.dart` | CR-03 hero 50%, CR-04 13 rails/type + per-type prefs + migration, CR-05 2-column per-type art. |
| `phase4_m3_test.dart` | CR-07 collapse/expand + size band + inset, CR-08 Senpai entry/shell, CR-13 glass/haptics/shimmer/press/parallax/Hero. |
| `phase4_m4_test.dart` | CR-09 schema migration/backup/custom lists/All/sorts, CR-10 multi-save/check/create. |
| `phase4_m5_test.dart` | CR-12 landscape entry/restore, both readers, safe areas/no overflow. |
| `phase4_m7_test.dart` | CR-06 all densities + adaptive/monochrome + BrandMark, CR-11 inert Sources. |

Existing Home, navigation, Phase 3, settings, service-gate and route tests remain
green.

---

## 9. TUNE_LOG overrides

Full details and revert paths are in `docs/TUNE_LOG.md`. Summary:

| Surface | Old | New | Kit |
|---|---|---|---|
| Home hero height | 416 dp | **50%** (422 dp at 844) | 416 dp |
| Hero dots | separate 36 dp band | inside hero, 12 dp from bottom | 36 dp |
| Quick-tile gap | 12 dp | 0 dp | 12 dp |
| S37 avatar | 96 dp | **112 dp** | 72 dp |
| S37 title | 36 sp | **40 sp** | 32 sp |
| S37 name | 17 sp | **18 sp** | 17 sp |
| Dock height | 54.9 dp | **62 dp** (+12.9%) | 54.9 dp |
| Hamburger | 45 dp | **51 dp** (+13.3%) | 45 dp |
| Dock glyph | 24 dp | **27 dp** (+12.5%) | 24 dp |
| Dock tint | `0xCC101013` | **`0xB3101013`** | `0xCC101013` |
| Dock blur | 24 | **24** (unchanged) | 24 |
| Shell inset | 112 dp | **124 dp** `[DERIVED]` | — |

All other Phase 4 numbers are kit tokens or `[DERIVED]` values recorded in
`docs/PHASE4_DECISIONS.md`.

---

## 10. Number audit

| Token | Value | Source |
|---|---|---|
| Hero height | 50% of screen | CR-03 USER-OVERRIDE |
| Hero parallax | 24 dp | `[DERIVED]` = 3 × kit 8 dp step (P4-D26) |
| Hero rotation | 5000 ms | `[KIT] 06 §7.2` |
| Background crossfade | 700 ms | `[DERIVED]` midpoint of CR-14 600–900 ms |
| Ken Burns | 6% over 4 s | `[DERIVED]` gentle CR-14 default |
| Dock / menu / glyph | 62 / 51 / 27 dp | CR-07 USER-OVERRIDE |
| Shell bottom inset | 124 dp | `[DERIVED]` |
| Glass blur | 24 dp | `[KIT] blur.glass` |
| Glass tint | `0xB3` base, clamp 0.40–0.88 | CR-07 USER-OVERRIDE |
| Press scale | 0.97 / 120 ms | `[KIT]` press token |
| Skeleton shimmer | 900 ms | `[KIT]` skeleton token |
| Save check | 650 ms | P4-D37 |
| My List top pill / avatar | 64 / 42 dp | `[DERIVED]` P4-D34 |
| My List grid aspect | 0.51 | `[DERIVED]` P4-D34 |
| S37 avatar / title / label | 112 dp / 40 sp / 18 sp | USER-OVERRIDE |
| Save sheet check | 650 ms | P4-D37 |

No raw frame pixel is used. No kit number was changed silently.

---

## 11. CR-14 background inventory

- User folder: **30 pictures**. Bundled: **20** largest by pixel area.
- Bundled bytes: **4,508,836 B (4.3 MB)**; per-file 31,554–657,091 B.
- Format: progressive JPEG, 1080 px wide, quality 80; sRGB.
- Budget: under 20 files / 25 MB, so no split bundle is needed.
- Not bundled: 10 smaller pictures, listed in `docs/ASSET_INDEX.md` and
  `docs/PROFILE_BACKGROUND_MANIFEST.json`.
- Provenance: all marked **user-provided** in `docs/ASSET_INDEX.md`.
- Runtime: random start, shuffled no immediate repeat, preload only next,
  decode at screen width, max 2 decoded, corrupt files skipped, timer stops
  off-screen/background.
- Reduce motion or the Appearance toggle: static picture, no timer.
- Bottom fade: transparent → transparent → black at stops **0, 0.34, 0.58, 1**;
  no visible edge.

---

## 12. Phone checklist

1. Install `app-debug.apk`; open About and confirm **Phase 4** / `2026-11-29 09:17`.
2. Cold start: X mark zooms into itself over ~1.6 s, then Who's watching.
3. Warm resume: launch animation is skipped.
4. Who's watching: top-half picture dissolves into black; You + Add; Login says
   "Not configured"; no Kids Mode; Manage profiles pill.
5. Wait 5 s and confirm the picture crossfades; confirm no immediate repeat;
   toggle Rotating background off and confirm a static picture.
6. Enter Home: hero starts at the top behind the status bar at 50% height, with
   no line at either fade; quick tiles sit directly below.
7. Scroll down past the hero: dock pill collapses into the hamburger; scroll up:
   it returns. The hamburger stays fixed and the last card is not covered.
8. Open the hamburger: four content types plus Senpai at the bottom; Senpai
   shows one Free and three "Unlock with tokens" cards.
9. Open Customise Home: 13 rails; hide and reorder; switch type and confirm the
   other type keeps its own order.
10. Open Genres: two-column tiles; switch type and confirm the art set changes.
11. My List: top pill with avatar, MOVEXA LIST + "Your saved titles", search,
    3-dot menu, type pill follows Home, status chips, custom lists, six sorts.
12. Save a title: multi-select default + custom lists; check animation; saved
    state on card/detail; clear all boxes and confirm it leaves the list.
13. Open a manga/novel reader and the trailer: rotate to landscape; exit and
    confirm portrait returns.
14. Settings > Appearance: glass intensity, animation style, eight accents,
    reduce motion, rotating background, Ken Burns, launch animation, haptics.
15. Enable reduce motion: launch fades, hero/parallax stops, shimmer stops,
    background is static, Hero transition is disabled.
16. Disable Wi-Fi/data: every Phase 4 surface still works.

---

## 13. Remaining work and stop point

Phase 5 (comments/public profiles) is **not started**. Still deferred:

- Chat, shared watchlists, account deletion/export (D-TOK-16).
- Real-money Premium, token earning/spending (Phase 6/10).
- Real sources, providers, scrapers, auto-resolution implementation (Q-103).
- Real player, playback, downloads, DRM, Cast/TV.
- Real metadata, recommendations, notifications, trackers.
- Senpai roaming/touch/token unlock (spec in `S88_Senpai.md`).

**Stop here.** Phase 4 is closed pending the user's ASKs below.

---

## 14. ASK / NEEDS-USER-DECISION

| ID | Question | Current build | Recommendation |
|---|---|---|---|
| Q-102 | Manga/Novels use Reading / Plan to read? | Uses those verbs | **Yes** |
| Q-103 | Source origin for automatic resolution? | Spec only; Sources placeholder | **Licensed or user-provided only** |
| Q-104 | Does All show all four types with custom lists excluded? | Yes, default lists only | **Yes** |
| Q-105 | Does the dock pill collapse into the fixed hamburger? | Yes; hamburger fixed | **Yes** |
| — | "You" is the local guest profile, not a signed-in account | Guest | Confirm |
| — | No visual references for S02, S30, S34, S35, S83, S88, S89 | Spec + kit | Confirm or supply frames |
