# Batch A2 — state

**Updated:** 3 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Position:** M4 DONE. Next: M5 streaming logos.

## Baseline

| Item | Value |
|---|---|
| Baseline commit | `86c416f` — `batch A: report and handoff` |
| Tag | `batch-a-done` on `86c416f` |
| A2 baseline commit | `c23449b` — `batch A2: baseline` |
| App backup | `D:\MOVEXA_BACKUPS\app_pre_batchA2_2026-12-01.zip` (332,596,778 bytes; 3,241 entries) |
| App SHA-256 | `D11120D3B40ED22B837BDE1E8B471A02FE22DC97B4B4CE1854AADD1D63F77072` |
| SPEC_V2 backup | `D:\MOVEXA_BACKUPS\SPEC_V2_pre_batchA2_2026-12-01.zip` (1,062,623 bytes; 416 entries) |
| SPEC_V2 SHA-256 | `DC27072A3D3444419EAF3C2BFD59DBA2600819B5A8688780738587C131B42513` |
| Asset inventory | `docs\ASSET_INVENTORY.md` — 3,038 files, 68,262,223 bytes |
| Device | `RZ8N824RNGF` (SM-A217F, 720 × 1600, Android 12, 60 Hz) — authorised and used for the M2/M3 device work |
| `.gitignore` check | Captures, `build_logs\` and build outputs stay out of git |

## Milestones

| Milestone | Status | Evidence | Next |
|---|---|---|---|
| M1 hero, dock, catalogue | DONE | `ddb6106`; `batch_a2_m1_test.dart` (CR-35 hero line, CR-36 Tokens dock/no Sources, CR-38 origin/language/count rules); analyze 0; 212 tests green; debug APK built | — |
| M2 performance first pass | DONE | `8ebdfc9`; `batch_a2_m2_test.dart` (Auto thresholds, Off/On override, low-RAM); `phase41_m5_test.dart` (On removes blur); analyze 0; 216 tests green; debug APK built; stable Home 9.5–14.8 %, My List 0.7 %, route settle 12.1 % (see `docs\BATCH_A2_PERF.md`) | — |
| M3 launch animations V3 | DONE | `0eeaef0`; `batch_a2_m3_test.dart` (migration, timing, distinct widget structures, modes/preview, manifest/Kotlin, X hold golden); analyze 0; 231 tests green; debug APK built; device X/M/dragon preview and launch sheets, alias switches, reset (see M3 detail) | — |
| M4 filters and rail chips | DONE | `batch_a2_m4_test.dart` (facet generation/counts/validity, India nesting, Asian shortcut, rail sets/session/one-line swap, See All persistence); analyze 0; 250 tests green; debug APK built; device chips for all four types, filter sheet, combined chip+facets, persistence and Reset (see M4 detail) | — |
| M5 streaming logos | NOT STARTED | — | Optimise supplied logos, provider data |
| M6 companions | NOT STARTED | — | Gallery, overlay, settings |
| M7 settings, player, tokens | NOT STARTED | — | Registry/audit, local player, readers, S74 |
| M8 home look + performance second pass | NOT STARTED | — | Flagged surfaces, final tables |

## M1 detail

- CR-35: `AppSizes.heroHeightFraction = 0.58`; quick tiles begin exactly at the hero bottom; 12 % poster zoom with cover fit and parallax. Decision `D-TOK-68`.
- CR-36: dock is Home, My List, Tokens, Profile + round switcher; S16 Sources tab/route/screen removed; Tokens icon is a crown; balance badge shows the mock balance. Decision `D-TOK-70`, `D-TOK-71`.
- CR-38: 46 original titles per type; `origin`, `kind`, `format`, `status`, `colour`, `demographic` fields; origin rules enforced by test; language badges/suffix/DUB/SUB only for Anime and Movies & Series. Decision `D-TOK-69`.
- Repair during resume: notification fixtures were clock-fragile (at 01:30 the "2 h ago" samples fell on yesterday and the Today/Yesterday groups vanished). Sample times are now calendar-anchored. No product behaviour changed.

## M3 detail

- **Designs and migration.** `AppFace` is now `x`, `m`, `dragon`; X is the default. Legacy `classic` → M and `crescent`/`defaultFace` → X. The old `preview_classic/crescent/default` assets were deleted. The three supplied 1024 px designs are the only artwork used.
- **Assets.** `tools/generate_launch_assets.py` (re-runnable, local files only) writes the 512 px M/dragon launch art, the 200 px Settings previews, all five launcher densities (legacy, round, adaptive foreground) and the two X stroke PNGs. The X split assigns every opaque pixel to exactly one stroke and verifies that the union is byte-identical to the supplied `assets/branding/logo.png`; the red ribbon stays with the bottom-left-to-top-right piece. `test/goldens/launch_x_hold.png` plus a raw-pixel comparison prove the hold is the supplied asset, not a redraw.
- **Animations.** X: the top-left-to-bottom-right stroke enters from the right, the bottom-left-to-top-right stroke from the left, `easeOutBack` overshoot, 1.0 → 1.08 → 1.0 pop, impact ring/sparks/shake, then the full mark holds. M: three vertical slices converge from left/top/right. Dragon: a ring draws and the artwork reveals through a growing rounded mask. Each has its own impact colour.
- **Settings.** `Settings > Appearance > App icon & launch` shows the three supplied designs, a live preview running the real `LaunchMark`, Replay, Full/Short/Off, and reset. Full is 2.6 s, Short 1.4 s, Off a static 1.6 s hold. The preview holds the static full mark after completion. Reset restores X + Full.
- **Launcher alias.** Three activity-aliases (`LauncherX`, `LauncherM`, `LauncherDragon`); X enabled by default. `MainActivity` switches with `PackageManager.DONT_KILL_APP`. Because disabling the alias that launched the task finishes it, the switch is deferred to `AppLifecycleState.paused`/`detached` in `MovexaApp`; the preview is not interrupted. Device proof: M → Home changed `enabledComponents` to `LauncherM` with PID 1902 alive; X → Home changed it to `LauncherX` with PID 5789 alive. Launcher search showed the changed icons.
- **Device evidence** (`build_logs\`, uncommitted by design):
  - X Full preview, final 12-frame sheet: `a2_m3_contact_x_preview.png`; X Full cold launch: `launch_x_final.mp4`, sheet `a2_m3_contact_x_launch.png`.
  - M preview: `a2_m3_contact_m_preview.png`; M Full cold launch: `launch_m_final.mp4`, sheet `a2_m3_contact_m_launch.png`.
  - Dragon preview: `a2_m3_contact_dragon_preview.png`; Dragon cold launch: `launch_dragon.mp4`, sheet `a2_m3_contact_dragon_launch.png`.
  - Short: preview `preview_x_short2.mp4` (label `X · Short`), cold launch `launch_x_short_final.mp4`; profile picker at ~6.9 s versus ~8.6 s for Full. The 0.32 s Short arrival can fall between the device recorder's samples; the preview recording and the timing test are the motion evidence.
  - Off: `a2_m3_off_final.png` (static X, `Off` selected) and `launch_x_off.mp4` (static hold, no animation).
  - Reset: `a2_m3_reset_final.png` (X + Full restored, snackbar); persisted prefs read back `x`/`full`; `.LauncherX` launched successfully afterwards.
- **Device state at handoff:** design X, Full, enabled alias `LauncherX`, app left on the App icon & launch page.
- **Checks:** `flutter analyze` 0; full `flutter test` 231 passed; debug APK built and installed on `RZ8N824RNGF`.

## M4 detail

- **CR-39 facets.** `content_filters.dart` is now a type-aware model: Movies & Series get Format, Origin (including the India parent + Hindi/South Indian/Other Indian region layer and the Asian shortcut), audio dubs, year, genre, rating and sort; Anime gets Kind, grouped Format (TV, Movie, OVA or ONA, Special), status, season, audio, genre, rating and sort; Manga gets Kind, colour, status, demographic, genre, year, rating and sort; Novels get Kind, status, genre, year, rating and sort. No language facet exists for Manga or Novels, and Anime has no free Origin list. Counts come from the same predicate as the grid; zero-result options are hidden. Active values appear as removable chips, the filter button shows the active count, and Reset clears the page's filter object.
- **CR-40 chips.** A one-line muted chip bar sits under every rail title; Mix is first and default. General rails show the full requested set (Movies & Series `Mix, Movies, Series`, Anime `Mix, Series, Movies`, Manga `Mix, Manga, Manhwa, Manhua`, Novels `Mix, Light novels, Web novels`). Format-specific rails show only chips that have real titles in that rail, so no chip opens an empty row. The list swaps inside a 220 ms fade/slide `AnimatedSwitcher`; the rail height does not jump. State is keyed by content type + rail for the app session, shared with that rail's See All page.
- **Integration.** Home passes a stable `filterKey` per rail See All page, and `SeeAllScreen` combines its segment with the filter object. Genres, scoped/universal search and provider pages pass their type to the same sheet; universal search keeps only the common Genre facet so it cannot offer a type-specific contradiction.
- **Catalogue.** Expanded Movies & Series data now carries `region` (Hindi / South Indian / Other Indian) for every Indian title. Rails expose up to 30 unique real titles instead of six repeated ones, so each chip has enough local results.
- **Device evidence** (`build_logs\`, uncommitted by design):
  - `a2_m4_movies2.png` (Movies & Series Trending: Mix/Movies/Series, Movies selected and row changed); `a2_m4_scrolled.png` (Mix default).
  - `a2_m4_anime_trending.png` and `a2_m4_anime_movies.png` (Anime `Mix, Series, Movies`, Movies selected and row changed).
  - `a2_m4_manga_home.png` / `a2_m4_manga_manhwa.png` (Manga `Mix, Manga, Manhwa, Manhua`, Manhwa selected).
  - `a2_m4_novel_home.png` / `a2_m4_novel_light.png` (Novels `Mix, Light novels, Web novels`, Light novels selected).
  - `a2_m4_sheet.png` / `a2_m4_sheet2.png` (facets with counts, Asian shortcut, India region, empty `Other Indian` hidden, Hindi selected); `a2_m4_sheet3.png` / `a2_m4_sheet4.png` (year/rating/sort and Apply).
  - `a2_m4_combined.png` / `a2_m4_combined_movie.png` (Filters · 1, removable `Origin · India · Hindi`, rail Movies + facet combined, 1 title); `a2_m4_persist.png` (same state after leaving and reopening the page); `a2_m4_reset.png` (Reset returns to all 15 Movies, rail chip kept).
- **Checks:** `flutter analyze` 0; full `flutter test` 250 passed; debug APK built and installed on `RZ8N824RNGF`. Decision logged as `D-TOK-75`.

## Working tree

M4 code and tests are committed as `batch A2: M4 filters and rail chips`; this state/decision update is the follow-up docs commit. `build_logs\` remains uncommitted by design.

## Known problems / questions

- Source-route enum stubs (S17–S23, S25–S28) remain in the route catalogue for the spec graph but have no settings or UI entry point. Logged in `D-TOK-70`.
- Home still shows a "Streaming services" provider row from the earlier design. It is not a Sources tab/screen; M5 replaces the provider data and the final review should confirm the row is only the requested service branding surface.
- No device blocker: `RZ8N824RNGF` is present and was used for the M2/M3/M4 captures.
