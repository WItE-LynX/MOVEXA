# Batch A4 — plan

**Date:** 4 December 2026
**Baseline:** `a464c53`, tag `batch-a4-start`
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Rules:** A3 network allowlist and no-provider/no-scraper rules stay. Batch B is not started.

## Milestones

| Milestone | Scope | Why this order | Gate |
|---|---|---|---|
| M1 | CR-55 dock collapse regression; CR-56 archive and streaming removal | Fix the visible regression and shrink the product before rails/assets work. | Regression test, all five tabs, archive tag/branch/zip + restore doc, debug APK, evidence |
| M2 | CR-63(c) performance first pass | The new rails will add images; make the decode/rebuild path safe before adding nine rails per type. | Profile `MOVEXA_FRAMES` + PSS, targets reported plainly |
| M3 | CR-57 Movies & Series rails; CR-58 Anime/Manga/Novel rails; CR-59 two-pane See All | Rail data and See All are one user flow. | Data validation, chip tests, See All tests, device captures |
| M4 | CR-60 Filters V3 | The universal sheet needs the final rails/facets to test. | Facet validity/count/persistence/contradiction tests, device captures |
| M5 | CR-54 Companions V2 | Independent of rails; needs a clean state model and effect budget. | State-machine/menu/pooling/lock tests, device frame sequences |
| M6 | CR-61 Token Economy V2; CR-62 likes and notification settings | Economy and likes share the profile/settings boundary and release-account states. | Mock ledger/dev tool tests, notification filter tests, Like tests, release copy |
| M7 | CR-63(a)(b)(d) aesthetic pass, final performance, APK/payload recheck | Final visual consistency and measurements after all new surfaces exist. | Full gates, release APK, device pass, report/trace/scans |

## Implementation notes

- **CR-55:** write a failing regression test first (Home, My List, Search, title, Settings); find
  the breaking commit with `git log`/`git bisect`; keep the round switcher fixed and animate only
  the pill. The setting is On by default and persisted.
- **CR-56:** tag/branch/zip first, then remove Home row, S52, S91, S15 entries, provider facets,
  Customise Home entry, routes, settings, bundled logo assets and ASSET_INDEX rows. Keep
  `user_assets\streaming_logos` untouched. Record the APK delta.
- **CR-57/58:** rail definitions become data-driven (id, title, chips, predicate). Use original
  sample titles only; extend the catalogue until every visible chip has ≥8 valid results and the
  CR-38 validation passes. AniList chips map to real query parameters (format, country, status,
  season, year, tag, sort); hide any chip the query cannot back.
- **CR-59:** left pane option list + right `GridView.builder`; one scroll notification for the
  dock; filter sheet reuses CR-60; prefetch near 70 %.
- **CR-60:** one `FilterSheetV3` used by See All, Search and Genres. Ten sections, live count,
  removable chips and Reset. Facets are generated from the current result set; hide empty ones.
- **CR-54:** keep the supplied frames. Add a state machine with eased transitions, anticipation,
  squash/stretch, blink, weighted idle variety, natural facing, a one-tap action menu and pooled
  vector effects. No PNG changes.
- **CR-61:** remove every watch-time earning string/logic. Mock ledger in debug/profile; release
  shows "coming with accounts". No ad SDK. Economy table and anti-abuse contract in the spec.
- **CR-62:** local like store per profile/title; demo counts only debug/profile; notifications
  group persisted and read by S14.
- **CR-63:** shared soft-gradient/glow/glass motion tokens; display-size image decode, bounded
  cache, lazy builders, no rail rebuild on scroll, 70 % prefetch. Re-measure the five required
  surfaces and report misses.

## Visual references (R1)

| Screen | Screenshot IDs | What is matched | Differences on purpose |
|---|---|---|---|
| Home | U-0001..U-0004, U-0017, U-0018 | hero, quick actions, rail density, dock | new rail names/chips and no streaming row are product changes |
| See All | U-0005, U-0006 | grid density, poster cards | left choose-option pane is new |
| Search | U-0009, U-0010, U-0016; filters U-0012..U-0015 | search bar, recent searches, sheet feel | universal ten-section sheet replaces old facets |
| Title detail | U-0019..U-0021, U-0026..U-0030 | hero, actions, sections, share | Like button is new |
| Settings | U-0136, U-0137 | grouped list, headers | dock/notification rows are new |
| Appearance | U-0201, U-0202 | grouped appearance controls | dock setting is new |
| Navigation bar | U-0367, U-0368 | glass pill and round switcher | collapse animation is the CR-55 fix |
| Streaming services | U-0100, U-0101 | archive only | feature is removed in A4 |
| Genres | U-0091, U-0092 | grid look | Filters V3 is new |
| My List | U-0124, U-0273 | chips/list density | dock behaviour only |
| Notifications | U-0217, U-0375 | grouped settings | likes/comments group is new |
| Customise Home | U-0365, U-0366 | reorder rows | rails are replaced; streaming entry removed |

**No visual reference:** S74 Tokens V2, S85 Companion artwork/settings, S87 notification
settings, S88 Senpai V2, S91 streaming provider (archived). Build from the spec, kit, shared
design blocks and existing shell; flag in the report.

## Tests and gates per milestone

1. `flutter analyze` — 0 issues.
2. `flutter test` — full suite green.
3. `flutter build apk --debug` — green.
4. Device pass per the ADB whitelist; captures only in `/sdcard/MOVEXA_TEST/`, pulled local,
   deleted from the phone, never committed.
5. Commit `batch A4: Mn <name>` and update `docs\BATCH_A4_STATE.md`.
6. Final STEP 3: profile `MOVEXA_FRAMES` for Home, My List, route settle, See All, title, Senpai,
   Tokens; then release arm64 and the 3 heaviest scenarios. Report build vs raster and PSS.

## Risks

- CR-57/58 data volume (up to 36 rails) can make the sample catalogue validation heavy; generate
  original data deterministically and test every chip.
- CR-59 at 1080×2256/360 dp needs a measured pane width and strict overflow tests.
- CR-54 effect count and companion state changes can cost frames; cap/pool and skip under
  reduce-motion/Performance mode.
- CR-61 must not leak mock earning into release; gate by build mode and test the release branch.
- CR-63 image prefetch can increase memory; use the 128 MB decoded cap and display-size decodes,
  and report PSS with the cache warm.
