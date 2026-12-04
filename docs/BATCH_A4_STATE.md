# Batch A4 — state

**Updated:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Position:** STEP 0 complete. STEP 1 complete (spec commit `98aab6a` in `SPEC_V2`; plan and
decisions written). STEP 2 starts at M1 (CR-55 + CR-56).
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

## In flight

- STEP 2 M1: CR-55 dock collapse regression and CR-56 streaming archive/removal.

## Next

1. Archive streaming services (tag/branch/zip + `docs\ARCHIVED_FEATURES.md`).
2. Reproduce and fix the dock collapse regression with a failing test first.
3. Remove the streaming feature and assets; run gates; commit M1.
4. Continue M2 CR-63(c) performance pass.

## Known problems

- None at STEP 0. Watch for the pre-existing raw literals outside the theme (reported in A3) and the two A3 image-decode performance misses; CR-63 must address the decode path.
