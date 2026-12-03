# Batch A2 — state

**Updated:** 3 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Position:** M6 DONE. Next: M7 settings, player, tokens.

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
| M5 streaming logos | DONE | `batch_a2_m5_test.dart` (manifest/asset completeness, 78 providers, types, coverage, tone policy, tile rendering, Home/S52/S91 logos, S52 browsing line); `tools/optimize_streaming_logos.py` + `--self-test`; analyze 0; 260 tests green; debug APK built; device Home/S52/S91 dark + light (see M5 detail) | — |
| M6 companions | DONE | `batch_a2_m6_test.dart` (143 seed/asset completeness, free/locked/price, mock ledger, release refusal, reset keeps unlocks, behavior, visibility, gallery unlock/filters, S85 controls, overlay hide); analyze 0; 273 tests green; debug APK built; device gallery/grant/unlock/S85/roaming (see M6 detail) | — |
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

## M5 detail

- **CR-41 mapping.** All 78 supplied primary PNGs map to 73 unique brands and 78 provider entries: 12 existing providers stay, 66 new brands come from the remaining files, and only 5 supplied alias files collapse (`prime`, `apple`, `disney`, `hbo`, `paramount`). The five existing providers with no supplied file (`jiohotstar`, `hulu`, `peacock`, `sonyliv`, `zee5`) keep the neutral initial tile. Full table in `docs\BATCH_A2_LOGO_MAP.md`; decision `D-TOK-76`.
- **Re-runnable pipeline.** `tools\optimize_streaming_logos.py` reads the read-only user folder, normalises filenames case/punctuation-insensitively, fuzzy-matches known brands (0.90 threshold), and fails if any supplied file is unmapped. It writes 256 px transparent PNGs, 21 `_light` alternates, `provider_seed.dart`, the manifest and the mapping doc. `--self-test` covers normalisation and fuzzy matching; `build_logs\a2_m5_optimize.log` shows `providers=78 files=78 logos=73 light=21`, 0 unmatched files.
- **Types and catalogue.** Every provider carries Movies & Series except Crunchyroll; 15 carry Anime; no Manga or Novel provider. Expanded local catalogue titles now rotate through the same provider pools, so each provider page has titles of a type it carries; the unmatched `bilibili` entry was removed.
- **Tiles.** 256 px logo art with 12 % padding inside a 28 %-radius rounded tile, decoded at display size. Visual review on both backings fixed 8 dark tiles, 31 light tiles and 34 theme-following marks; all 21 supplied light alternates are used. Home shows 12 featured logo-backed providers; See All lists all 78. S52 carries the exact line “Browsing only. Titles still play through your own source”.
- **Tests.** `test\batch_a2_m5_test.dart` covers manifest/assets/dimensions, provider ids/types, catalogue coverage, tone counts, tile rendering and Home/S52/S91 logo presence; the existing CR-27 test was updated for real logos.
- **Device evidence** (`build_logs\`, uncommitted by design): `a2_m5_02.png`/`a2_m5_03.png`/`a2_m5_04.png` (Home logo row, dark), `a2_m5_14.png` (Home row, light), `a2_m5_05.png` (S52 grid + browsing line, dark), `a2_m5_15.png` (S52, light), `a2_m5_06.png` (S91 Crunchyroll header, dark), `a2_m5_16.png` (S91 header, light).
- **Checks:** `flutter analyze` 0; full `flutter test` 260 passed; debug APK built and installed on `RZ8N824RNGF`. Script self-test passed.

## M6 detail

- **Bundled library.** All 143 supplied companions are in the app: 2,422 referenced PNG frames, 53,547,587 bytes. `tools\generate_companion_assets.py` copies only the frames used by the 21 supplied clips plus the gallery preview, writes `companion_seed.dart`, the pubspec markers and `docs\BATCH_A2_COMPANION_MAP.md`, and supports `--check`. Unreferenced frames and the 21 MP4 clips are not packaged. The 140 packs at 144 × 144 and 3 originals at 128 × 128 keep their art; standing height is 96 px at Medium on a phone.
- **CR-42 gallery.** Hitori Gotou is the one free companion (`order 0`); the other 142 are locked at a flat 90 tokens pending pricing. Senpai is a 143-entry gallery with preview/name/source/state/price, All/Unlocked/Locked filters, Summon/Dismiss and a mock token balance. The top-right dev menu (debug/profile only) grants 300 tokens and spends through `MockTokenService`; release uses `ReadOnlyTokenService` and shows “Unlock with tokens, coming with accounts.” Unlocks and balance persist under `settings_prefs`; resetting presentation does not clear them. Decision `D-TOK-77`, `D-TOK-78`.
- **Overlay.** One `CompanionOverlay` above routed content, one ticker, one `RepaintBoundary`, 24 fps cap (12 fps with Performance mode), frames decoded at sprite size × device pixel ratio (288 px at Medium on the 3× test device). The first precache logs `MOVEXA_COMPANION id=… frames=… decodePx=… approxKb=… fps=… size=…` to logcat. Only the sprite rectangle accepts taps; the rest passes through. Behaviour uses the supplied poses only: idle wander, sit after 9 s, sleep after a quiet minute, tap/double/long-press reactions, drag → fall → flop, haptics gated by the Haptics setting. Visibility follows Home only / main browsing tabs / every screen except launch, profile picker, players and readers; popups hide it temporarily. Reduce motion and Performance mode keep it visible but still. Decision `D-TOK-79`.
- **S85 controls.** Settings > Companion and artwork now carries presence, the gallery entry with unlocked count and balance, the active companion card, size (Small/Medium/Large), speed (Slow/Normal/Fast), Roam anywhere, Touch reactions, scope (Home only / Home and browsing / Every screen), idle behaviour (Wander/Sit/Sleep), frame-rate cap (24/12 fps), Decorative artwork and the three-empty-slot notice. Every control writes a pref and the overlay reacts without a restart.
- **Tests.** `test\batch_a2_m6_test.dart` (13 tests) covers the 143-entry seed and all 143 preview assets, free/locked pricing, mock ledger spending/persistence/refusal, reset keeping unlocks, behaviour transitions, visibility policy, gallery unlock + filters + dev grant, S85 persistence and the overlay hide rules. `phase4_m3_test.dart`, `navigation_test.dart`, `startup_test.dart` and `settings_screen_test.dart` were updated for the real gallery/controls. Widget tests pass `companionMotion: false` so the perpetual overlay ticker does not break `pumpAndSettle`.
- **Device evidence** (`build_logs\`, uncommitted by design): `a2_m6_06_senpai.png` (gallery, free Hitori + locked cards), `a2_m6_07_devmenu.png` / `a2_m6_08_grant.png` (dev grant, balance 300), `a2_m6_12_unlocked.png` (Dazai unlocked, balance 210, 2 unlocked), `a2_m6_26_companion_settings.png` / `a2_m6_27_companion_settings2.png` / `a2_m6_28_companion_settings3.png` (S85 controls), `a2_m6_38_roam_a.png` / `a2_m6_39_roam_b.png` (Performance mode On: visible but held), `a2_m6_45_roam_a.png` / `a2_m6_46_roam_b.png` / `a2_m6_47_roam_c.png` (Performance mode Off: roaming across the Home floor), `a2_m6_53_senpai_top.png` (3 unlocked, balance 120 after a second unlock).
- **Device state at handoff:** debug build installed; Performance mode Off (left off for the roaming capture). The mock ledger now holds 3 unlocked companions (Hitori, Dazai, Mafuyu) and 120 tokens from the device test, not a fresh install state.
- **Checks:** `flutter analyze` 0; full `flutter test` 273 passed; debug APK built and installed on `RZ8N824RNGF`.

## Working tree

M6 code, tests and generated companion assets are committed as `709d88c` (`batch A2: M6 companions`). This state/decisions/index update follows in `docs: batch A2 M6 state`. `build_logs\` remains uncommitted by design. M1–M5 are in history.

## Known problems / questions

- Source-route enum stubs (S17–S23, S25–S28) remain in the route catalogue for the spec graph but have no settings or UI entry point. Logged in `D-TOK-70`.
- Home's "Streaming services" row is the requested branding surface, not a Sources tab/screen. M5 replaced the data with 12 featured real-logo providers; See All lists all 78.
- No device blocker: `RZ8N824RNGF` is present and was used for the M2/M3/M4 captures.
