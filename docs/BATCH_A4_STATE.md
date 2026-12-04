# Batch A4 — state

**Updated:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Position:** STEP 0 complete. STEP 1 (record CR-54..CR-63 and write the plan) is next.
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

## In flight

- STEP 1: CR records, affected specs, `docs\BATCH_A4_PLAN.md`, spec commit.

## Next

1. Read `SPEC_V2\12_CHANGE_REQUESTS.md`, affected screen specs and `BATCH_A3_DECISIONS.md`.
2. Record CR-54..CR-63, update specs/decisions, recompute counts.
3. Write `docs\BATCH_A4_PLAN.md` with M1–M7, visual-reference table and risks.
4. Commit `batch A4: record CR-54 to CR-63 and plan`.
5. Start M1 (CR-55 dock regression + CR-56 streaming archive/removal).

## Known problems

- None at STEP 0. Watch for the pre-existing raw literals outside the theme (reported in A3) and the two A3 image-decode performance misses; CR-63 must address the decode path.
