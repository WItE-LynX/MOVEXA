# Batch A2 — state

**Updated:** 2 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Position:** M2 DONE. Next: M3 launch animations V3.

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
| Device | `RZ8N824RNGF` was authorised in Batch A; **not checked yet in this session** |
| `.gitignore` check | Captures, `build_logs\` and build outputs stay out of git |

## Milestones

| Milestone | Status | Evidence | Next |
|---|---|---|---|
| M1 hero, dock, catalogue | DONE | `ddb6106`; `batch_a2_m1_test.dart` (CR-35 hero line, CR-36 Tokens dock/no Sources, CR-38 origin/language/count rules); analyze 0; 212 tests green; debug APK built | — |
| M2 performance first pass | DONE | `batch A2: M2 performance` (this commit); `batch_a2_m2_test.dart` (Auto thresholds, Off/On override, low-RAM); `phase41_m5_test.dart` (On removes blur); analyze 0; 216 tests green; debug APK built; stable Home 9.5–14.8 %, My List 0.7 %, route settle 12.1 % (see `docs\BATCH_A2_PERF.md`) | — |
| M3 launch animations V3 | NOT STARTED | — | X/M/dragon designs, settings, device contact sheets |
| M4 filters and rail chips | NOT STARTED | — | Facets per type, rail chips |
| M5 streaming logos | NOT STARTED | — | Optimise supplied logos, provider data |
| M6 companions | NOT STARTED | — | Gallery, overlay, settings |
| M7 settings, player, tokens | NOT STARTED | — | Registry/audit, local player, readers, S74 |
| M8 home look + performance second pass | NOT STARTED | — | Flagged surfaces, final tables |

## M1 detail

- CR-35: `AppSizes.heroHeightFraction = 0.58`; quick tiles begin exactly at the hero bottom; 12 % poster zoom with cover fit and parallax. Decision `D-TOK-68`.
- CR-36: dock is Home, My List, Tokens, Profile + round switcher; S16 Sources tab/route/screen removed; Tokens icon is a crown; balance badge shows the mock balance. Decision `D-TOK-70`, `D-TOK-71`.
- CR-38: 46 original titles per type; `origin`, `kind`, `format`, `status`, `colour`, `demographic` fields; origin rules enforced by test; language badges/suffix/DUB/SUB only for Anime and Movies & Series. Decision `D-TOK-69`.
- Repair during resume: notification fixtures were clock-fragile (at 01:30 the "2 h ago" samples fell on yesterday and the Today/Yesterday groups vanished). Sample times are now calendar-anchored. No product behaviour changed.

## Working tree

Clean after `ddb6106`. `build_logs\` remains uncommitted by design.

## Known problems / questions

- Source-route enum stubs (S17–S23, S25–S28) remain in the route catalogue for the spec graph but have no settings or UI entry point. Logged in `D-TOK-70`.
- Device not yet checked this session; device work in M2/M3 is BLOCKED until `adb devices` shows `RZ8N824RNGF`.
