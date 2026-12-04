# Batch A4 — state

**Updated:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Position:** STEP 0 complete. STEP 1 complete (spec commit `98aab6a` in `SPEC_V2`; plan and
decisions written). STEP 2 M1 complete (CR-55 dock + CR-56 streaming removal). Next: M2.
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

## In flight

- STEP 2 M2: CR-63(c) performance pass, starting from the A3 Home decode and rapid-reversal
  measurements.

## Next

1. M2: CR-63(c) image decode/cache and scroll work; measure before/after; commit.
2. M3–M7 in `docs\BATCH_A4_PLAN.md` order.
3. STEP 3 device verification/performance/release APK, then STEP 4 trace/report/handoff/scans.

## Known problems

- Pre-existing raw literals outside the theme (player subtitle/scrim, reader theme options, dock
  chrome) remain; A4 adds none.
- A3 performance misses still apply to CR-63: Home poster decode **25.7 % jank / 141 ms** and
  rapid-reversal **25.3 % / p91 21.41 ms**.
