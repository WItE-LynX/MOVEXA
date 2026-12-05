# Batch A4 — state

**Updated:** 5 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Position:** STEP 0 complete. STEP 1 complete (spec commit `98aab6a` in `SPEC_V2`; plan and
decisions written). STEP 2 M1–M7 complete. STEP 3 non-device work complete (release APK, scans,
settings audit). The phone connected on 5 Dec at 20:39; the profile build was exercised and the
arm64 release build was installed at 21:30. The final-build device pass is partial (Home,
Anime/Manga/Novel, My List, 411 dp See All, filter sheet, performance/PSS); remaining
device-only items are in `docs\BATCH_A4_DEVICE_CHECKS.md`. STEP 4 complete (`ff2a7b7`
trace/report/handoff). **AniList is switched off in the product** per the owner's follow-up;
Home renders the exact CR-57/CR-58 ordered rails from the local placeholder catalogue (A4-D28).
Batch A4 is closed; Batch B is not started.
**Batch B:** not started (per task).

## Baseline

| Item | Value |
|---|---|
| Starting commit | `a464c53` — `batch A3: STEP 4 trace, report and handoff, A2 close-out` |
| Start tag | `batch-a4-start` on `a464c53` |
| Working tree | clean at start |
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a4_20261204.zip` |
| Backup SHA-256 | `43749E6B5CA1CA124F690132E92E41C5547461170408A425E93BF184648BAD25` |
| Backup size | 85,292,122 B (source, assets, docs, tests, tools; no `.git`, `build`, `.dart_tool`, `build_logs`, `visual_ref`, keystores) |
| Device | `RZ8N824RNGF` (SM-A217F, Android 12, 720 × 1600, 280 dpi, 60 Hz) — authorised |
| Phone storage | `/data` 54,147,052 KB total, 51,067,784 KB used, **2,948,196 KB free** (95 %) |
| `MY_FIXES.md` | Not present under `D:\MOVEXA\prompts`; nothing to import |

## Previous batch close-out (A3)

| Area | Status | Evidence |
|---|---|---|
| CR-47..CR-53 | DONE | A3 trace `docs\BATCH_A3_TRACE.md`; 364 tests; release/profile device pass |
| Batch A2 M1–M8, STEP 3/4 | DONE | `docs\BATCH_A2_STATE.md`, `docs\BATCH_A2_DEVICE_CHECKS.md`, `docs\BATCH_A2_REPORT.md` |
| A3 STEP 4 docs/scans | DONE | `a464c53`; analyze 0; 364 tests; companion check 143 / 2,422 / 53,547,587 B |
| Current release APK | baseline | 94,451,990 B — `B0BF80AA21FEF0A6CDD7E4C3636FDB4E48946DA9257691991C83A494A76C7696` |
| Current profile APK | baseline | 175,687,258 B — `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05` |

## Done

- STEP 0.1: git status clean; no stash; no WIP to commit or repair.
- STEP 0.2: tag `batch-a4-start`; source backup + SHA-256 recorded above.
- STEP 0.3: device present and authorised; free storage 2.95 GB (≥ 1 GB).
- STEP 1: CR-54..CR-63 recorded in `SPEC_V2/12_CHANGE_REQUESTS.md` (63 rows total); affected
  screen specs and token spec updated; `00_README` counts corrected to 82 active / 9 archived;
  spec commit `98aab6a`. `docs\BATCH_A4_PLAN.md` and `docs\BATCH_A4_DECISIONS.md` written.
- M1 CR-55: dock collapse now has one persisted setting (`app.dockCollapse`, default On) and one
  `DockVisibilityController` shared by Home, My List, Tokens and Profile through the root shell.
  The collapse threshold is the Home hero height (58 % of the window); the pill slides out while
  the fixed round section-switcher button stays in place. Root cause: the Home-only callback was
  introduced in `e4adbcf` (phase4 m3 dock collapse) and `RootShell` never passed it to the other
  tabs. Regression coverage: `test/batch_a4_m1_test.dart` (controller rules, Home, Tokens,
  settings-off, Appearance toggle persistence).
- M1 CR-56: streaming services removed after the archive was re-verified. Deleted S52/S91
  screens, `StreamingRow`, `StreamingBanner`, mock providers/seed, `ProviderTile`, app routes
  `s52`/`s91`, the Home rail, Settings and Customise Home entries, provider filter copy and the
  dead `MediaTitle.providerIds` field. Bundled `assets/streaming_logos` (78 logos + manifest) and
  `assets/providers/tmdb.png` are gone; `user_assets\streaming_logos` is untouched. Archive:
  `D:\MOVEXA_BACKUPS\archive_streaming_services\streaming_services_2026-12-04.zip`,
  1,273,374 B, SHA-256 `1BC5E1E1C7B99ED06631C226B7DC2DD42E5ED73E6D6401D2E935258A0868EA9A`.
  `docs\ASSET_INDEX.md` records the removal.
- M1 gates: `flutter analyze` 0; full `flutter test` **353 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `0761E11E0D4797D2B8DF2F0A7E04EC1906530ED14A4054C7100B2EFA78209E86`);
  all-ABI debug APK 234,474,392 B
  (SHA-256 `897D4E35653BFAE64D3A53A1352DEA16A26CDC27FA4EFA7410A871DFDE8AB0A6`).
- M2 CR-63(c): one artwork path in `lib\core\network\artwork_cache.dart` — allowlist check,
  `ResizeImage.resizeIfNeeded(width, height, NetworkImage(url))`, in-flight dedupe and a
  **128 MB** decoded prefetch ceiling on top of the user's Cache limit. `NetworkArtwork`,
  `Artwork`, Home posters/continue cards/hero and `CataloguePoster` now request display-size
  decodes (`cacheHeight` added), and `AppCache` also caps the cache at 240 entries. Home is a
  `CustomScrollView` with lazy rail slivers; rails and the See All grid use `PrefetchingList`
  (first 4, next 4 at 70 %). `test/batch_a4_m2_test.dart` covers allowlist/size rules,
  the 70 % threshold, the cache bound and widget wiring.
- M2 gates: `flutter analyze` 0; full `flutter test` **360 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `4E25F122491AD51E6AC7C692AD0CED5C6846257DBFAD9458B7FE49CCE6C1B34A`);
  arm64 profile APK 151,234,652 B
  (SHA-256 `7893E220A515F8030E9B98420B0C0359C5312CB508F01CBB9ABFCF3A1CA8320F`).
- M2 profile (`MOVEXA_FRAMES`, 60 Hz, live AniList images): Home scroll windows janky
  **4.3 / 11.4 / 7.6 / 18.4 / 9.8 %** (median 9.8 %) versus A3's 25.7 %; main window p90
  14.16–20.41 ms. Rapid reversal is still a miss: **28.0 % jank, p90 29.64 ms, worst 64.49 ms**
  (A3: 25.3 % / 21.41 ms), driven by raster/image loads (build p50 0.99 ms, raster p50 11.46 ms).
  Warm `TOTAL PSS` **175,668 KB** versus A3 release Home 173,615 KB. Remeasure after M3–M6 and in
  STEP 3; this is a first pass, not the final result.
- M3 CR-57/CR-58: `lib\core\content\rail_catalogue.dart` now owns the exact nine rails per type
  (36 definitions) in the briefed order, with the exact chip labels, predicate fields, sort and
  availability rules. `expanded_catalogue.dart` adds deterministic original titles and flags so
  every visible chip has at least eight real results; empty chips are hidden. Chips swap with an
  animation and are remembered per rail for the session. `NowPlayingRepository` supplies the
  clearly labelled sample ordering (real stats need Batch B). Legacy rail IDs and hidden rows
  migrate in `AppSettingsController`; Recommended For You scores the local library and falls back
  to Trending. `test/batch_a4_m3_test.dart` covers rail/chip order, chip coverage, deterministic
  Now Playing, the See All pane widths and 360 dp interaction.
- M3 CR-58 online: `AniListQueries.home` now requests one real AniList page per new rail (anime,
  manga and novel aliases), `AniListProvider.home` emits the new rail IDs, applies Kids Mode and
  sorts each rail, and falls back to local predicate matching if an alias is missing. The A3
  provider test now asserts the nine anime rail IDs.
- M3 CR-59: See All is a two-pane page (left animated option list 96–116 dp, right lazy grid),
  with the same chips, a fixed top-right Filters badge, session persistence, and a full-width
  grid for chip-less rails. Captured on `RZ8N824RNGF` at 411 dp, 360 dp and 1080×2256
  (`build_logs\a4_m3_now.png`, `a4_m3_seeall_rr.png`, `a4_m3_seeall_360.png`,
  `a4_m3_seeall_1080.png`; captures stay local and were deleted from the phone).
- M3 gates: `flutter analyze` 0; full `flutter test` **365 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `7988F05D2B3E82D0BB14235A7531D608728A96E732671DBC765393AFBE9B6A21`);
  installed and launched on the device.
- M4 CR-60: `lib\core\content\filter_sheet_v3.dart` replaces the old sheet body with ten
  collapsible sections (Sort, Year, Status, Minimum score, Season, Format, Genres, Language,
  Country, Length; unavailable sections are omitted). Rows show the muted current value, Genres
  has search, Country keeps the India parent/region nesting, Kind implies its Country and a
  contradictory Country clears Kind, and Apply shows the live result count. Reset restores
  defaults. Tag search, saved/quick presets and the tri-state genre control are gone from the UI
  (model fields remain for saved-state compatibility). The model adds `ContentSort.popular` /
  `trending`, `ContentLength` (A4-D06: short ≤12 eps / ≤60 min / ≤30 chapters; long >26 eps /
  >150 min / >100 chapters) and `minimumScore` at half-point precision; movie/TV status and a
  universal Country facet are now generated. Removable chips cover score and content length.
- M4 tests: new `test/batch_a4_m4_test.dart` (facet order/coverage, country order, length
  thresholds, score precision, ten-section sheet, Kind↔Country contradiction, Reset/Apply) and
  updated `batch_a2_m4_test.dart` / `batch_a3_cr49_test.dart` for the new sections and chips.
- M4 gates: `flutter analyze` 0; full `flutter test` **372 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `50B091CD66F284B6A92383601CCDDFC40175DB6111A165621CF0B1B43AAB11BE`);
  installed on the device. Captures at 411 dp: `build_logs\a4_m4_sheet.png` (collapsed ten
  sections), `a4_m4_sheet_sort.png`, `a4_m4_sheet_country.png` (Country = Japanese, Apply · 3),
  `a4_m4_sheet_genres2.png` (genre search "act") and `a4_m4_seeall_chip.png` (active
  `Country · Japanese` chip, Reset, 3 titles, Filters badge 1); phone copies deleted.
- M5 CR-54a: Osage-chan (`16xux7jd`) is the one free companion; Hitori Gotou is locked at
  **90 tokens** (A4-D17). `CompanionLibrary.freeCompanion` drives the default, reset and
  locked-art fallback; the gallery opens with Osage first. Generator `FREE_COMPANION_ID` changed,
  seed/map regenerated, and the byte check still reports **143 companions / 2,422 frames /
  53,547,587 B, 0 mismatched**.
- M5 CR-54b/c: `CompanionBehavior` now has the A4-D09 clocks (Sit 20 s, Sleep 40 s, Walk 15 s,
  Joy/Dance 12 s, Smile/Greet 4 s), weighted idle flavours, settle-vs-wander cycles and
  interruption rules. `CompanionOverlay` bridges states with transforms only (0.22 s fade/pop,
  anticipation squash, landing recovery, breath, eased facing). Per the user's A4-D21 override,
  the pre-M5 touch map is back: a 550 ms hold opens the action menu, a tap pets, a double tap
  cheers, and drag/throw moves the companion. The menu still closes with a 150 ms fade on one
  option tap, closes on outside tap, and a tap on a held pose reacts in place.
- M5 CR-54d: `CompanionEffectSystem` now pools eight original vector effect kinds (hearts,
  sparkles, stars, sweat, notes, zzz, blush, confetti) with a 64-particle cap and one painter;
  Settings > Companion and artwork has a persisted **Special effects** switch (default On,
  A4-D20), and Performance/reduced motion suppress the layer.
- M5 tests: new `test/batch_a4_m5_test.dart` (swap/lock, timings, interruption, idle variety,
  hold-open menu/close/outside tap, held-pose reaction, pooled effects, static full opacity);
  updated `batch_a2_m6_test.dart` and `batch_a3_cr47_test.dart` for Osage and the restored hold
  gesture. `flutter analyze` 0; full `flutter test` **386 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `CCD3AE1331C6A03AC8E98767DAEC5859F30230C498FFE131D73A0294AB74AAA3`).
- M5 device evidence on `RZ8N824RNGF`: `build_logs\a4_m5_gallery.png` (Osage first and “Free”,
  Hitori unlocked on this test profile, 143 companions and 3 unlocked), `a4_m5_menu.png` (the
  action menu opened by a 550 ms hold; all 13 actions and the Companions shortcut),
  `a4_m5_sit.png` (menu closed and seated), `a4_m5_after_sit.png` (automatic behaviour after the
  hold), `a4_m5_effects.png` (hearts above the head after petting) and
  `a4_m5_settings.png` (Special effects switch On). Phone captures were deleted from
  `/sdcard/MOVEXA_TEST`; local captures stay out of git. Hitori's 90-token price and the release
  lock are covered by `test/batch_a4_m5_test.dart`.

- M6 CR-61: `TokenService` now implements Token Economy V2 — daily reward 3 (day-7 +7), rewarded
  ad 1 (max 5/day, 30 s mock cooldown), verified invite 1 Premium day (max 10/month and 30 total),
  UTC-day reset via the mock clock, 169/549 redemption and append-only history. Watch time,
  earning sessions, heartbeats, completion rules and the 30-day lock are gone. Release is
  read-only: no claims, no dev tools, no fake balance; S74 shows “coming with accounts” states.
  The S74 rewrite adds balance, daily streak, ad pips/cooldown, invite counters, Premium packs,
  history (2 rows after one daily + one ad claim) and a debug/profile dev tool (grant 300, advance
  clock, clear cooldown, reset). `test/batch_a4_m6_test.dart` covers the economy, caps, streaks,
  redemption, release authority and the S74 widgets.
- M6 CR-62 likes: `LocalLikeService` persists one liked state per profile/title under
  `likes.<profileId>.<titleId>`; the Title Detail action row has a heart with a 0.24 s pop and
  haptic. Demo counts are deterministic FNV values 120–8919 in debug/profile only and null in
  release/Kids Mode; the heart still works locally in every mode. No count is sent or invented
  offline.
- M6 CR-62 notifications: `AppSettingsController` persists the S87 master “My likes and comments”
  (default off) and three sub-toggles (replies to my comments, likes on my comments, likes on my
  replies; default on) plus a section reset. S14 filters its social fixtures by the effective
  master+sub state; release shows the designed empty inbox with no restore action. The Batch B
  contract (identity, counts, rate limits, preference sync, payload, dedupe, blocking) is recorded
  in `SPEC_V2\14_NETWORK_AND_METADATA.md` §6.
- M6 spec corrections commit `23bfb6e` in `SPEC_V2`: S29/S31/S62/S63/S65/S66/S67/S74, CR-44,
  C-34/C-35, open questions Q-93–Q-96, phase plan, README counts/checks, decisions and the new
  likes/notification backend contract.
- M6 gates: `flutter analyze` 0; full `flutter test` **400 passed**; arm64 debug APK
  **209,397,847 B** (SHA-256 `572C6B546DEA07C22A490C83895CB9F585C87E5187D35F9A1A0788212D123210`);
  installed and launched on `RZ8N824RNGF`.
- M6 device evidence on `RZ8N824RNGF`: `build_logs\a4_m6_start2.png` (debug/profile app with
  local mock banner), `a4_m6_daily_claimed.png` (day-1 reward claimed, +3), `a4_m6_ad_claimed.png`
  (ad 1 of 5, +1, cooldown), `a4_m6_invite_full.png` (invite counters 0/10 · 0/30, copy and DEV
  simulate), `a4_m6_premium.png` (169/549 packs, 165/545 more), `a4_m6_history.png` (2 ledger
  rows, +1 and +3), `a4_m6_like.png` (filled heart, 1.5k demo count), `a4_m6_notif_settings.png`
  / `a4_m6_notif_settings2.png` / `a4_m6_notif_master_on3.png` (S87 categories, master off then
  on, three sub-toggles on), `a4_m6_inbox_off.png` and `a4_m6_inbox_social2.png` (S14 rows appear
  when the master is on). Phone captures were deleted from `/sdcard/MOVEXA_TEST`.

- M7 CR-63(a): one shared `AppPageTransitionsBuilder` (200 ms fade-through with a 2 % slide,
  instant under reduce motion) is installed in the app theme for every platform route; the
  Tokens premium/history switch uses an animated cross-fade/slide instead of a hard swap. No
  new raw colour or font size was added; new surfaces read the theme.
- M7 CR-63(b): `ArtworkCache` decodes posters at their display size (106.7 × 163.8 dp), heroes at
  viewport width, with `FilterQuality.low` and `gaplessPlayback`; the decoded-image cap moved
  from 240 to 400 so one full 216-poster feed plus heroes does not evict and re-decode itself
  (byte ceiling and the 128 MB prefetch budget are unchanged). Home and See All build 700/600 px
  ahead, rails prefetch 24 images, and the hero clock pauses while the hero is off screen.
- M7 CR-63(c) measurements on the local placeholder profile build (no AniList), 60 Hz,
  `MOVEXA_FRAMES`: Home steady scroll **2.0 % janky / p90 14.84 ms** (first pass 17.4 % /
  19.95 ms), rapid reversal **5.3 % / 15.42 ms**, My List **3.3–5.6 % / 15.67–16.18 ms**. A3
  baseline Home median was 3.3 % / 14.16 ms. A later live-feed build measured 3.3 % / p90
  14.88–15.03 ms steady but 41.6 % / 27.59 ms on the cold first scroll; that path is now off.
  The 10:26 title-route sample (23 frames, 39.1 %) is a back-navigation flush, not a comparable
  forward route-settle window, and is not used as evidence.
- M7 CR-63(d): profile APK **151,234,652 B**, SHA-256
  `630FC10B369D0E8E4994C1248FC78ED3B75DF392680B2BFE76B102F45A7F9666`; arm64 release APK
  **92,673,629 B**, SHA-256 `1B57C91961429FE79D35B9E7723250156322C8CE4679FFB0F9E2E9450E16B17B`;
  `flutter analyze` 0; full `flutter test` **407 passed**; all 143 companion packages rechecked. The AniList-off
  pivot changed only wiring: live Home now cannot override the exact rail catalogue.
- M7 follow-up A4-D28: `main.dart` leaves `MetadataService` unconfigured, so Home, Search,
  Genres and details use the local placeholder catalogue. The nine rails per type come from
  `homeRailsFor(type)` and keep their exact labels, order and chips; `test/batch_a4_m7_test.dart`
  asserts the ids and labels for all four types.
- Device pass (5 Dec): profile APK installed at 20:39 and release arm64 at 21:30 on
  `RZ8N824RNGF`. Home rails/chips, Anime/Manga/Novel, My List, 411 dp See All and the filter
  sheet were observed; `MOVEXA_FRAMES` windows and PSS 161,967 KB captured. Captures in
  `build_logs\a4_final_*`, `a4_seeall_pane.png`, `a4_filters_final.png`; phone copies deleted.

## In flight

- None. STEP 3 non-device work and STEP 4 docs are committed (`ff2a7b7`). The final-build
  device pass is partial; the remaining items are in `docs\BATCH_A4_DEVICE_CHECKS.md`.

## Next

1. Finish the device follow-ups: release Tokens/likes/notifications/Kids Mode, See All at
   360/1080, companion/dock re-run, See All/title frame timing.
2. Update `docs\BATCH_A4_DEVICE_CHECKS.md` and the handoff when each item is done.
3. Do not start Batch B.

## Known problems

- The final-build device pass is partial: the release Tokens/likes/notifications/Kids states,
  360/1080 See All, the companion re-run and See All/title frame timing were not observed.
- Device profile performance misses the target in most windows (best Home 3.6 %/15.12 ms;
  first pass 29.0 %/29.93 ms); the controlled local steady-state numbers still pass.
- Pre-existing raw literals outside the theme (player subtitle/scrim, reader theme options, dock
  chrome) remain; A4 adds none.
- Home/My List/route-settle numbers above are from the local placeholder profile build. The
  final build 6 has the same UI code plus the cache-cap 400 change, but its device pass could
  not be repeated; the numbers are the closest measured build, not a final-build capture.
- AniList code, queries, copy and the network allowlist remain in the tree for a later opt-in but
  are not wired at runtime. Settings copy still names AniList as the metadata source; relabel or
  remove it with the Batch B metadata decision.
