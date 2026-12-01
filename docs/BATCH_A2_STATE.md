# Batch A2 — state

**Updated:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Position:** STEP 0 DONE. Next: STEP 1 spec and plan.

## Baseline

| Item | Value |
|---|---|
| Baseline commit | `86c416f` — `batch A: report and handoff` |
| Tag | `batch-a-done` on `86c416f` |
| App backup | `D:\MOVEXA_BACKUPS\app_pre_batchA2_2026-12-01.zip` (332,596,778 bytes; 3,241 entries; excludes `build\`, `.dart_tool\`, `visual_ref\`, `.gradle\`, keystores and `key.properties`) |
| App SHA-256 | `D11120D3B40ED22B837BDE1E8B471A02FE22DC97B4B4CE1854AADD1D63F77072` |
| SPEC_V2 backup | `D:\MOVEXA_BACKUPS\SPEC_V2_pre_batchA2_2026-12-01.zip` (1,062,623 bytes; 416 entries) |
| SPEC_V2 SHA-256 | `DC27072A3D3444419EAF3C2BFD59DBA2600819B5A8688780738587C131B42513` |
| Asset inventory | `docs\ASSET_INVENTORY.md` — 3,038 files, 68,262,223 bytes |
| Device | `RZ8N824RNGF` authorised and online (SM-A217F, Android 12); 1.2 GB free on `/data` (98 % used) |
| `.gitignore` check | Captures, `build_logs\` and build outputs stay out of git |

## STEP 0 — baseline: DONE

| Item | Status | Evidence |
|---|---|---|
| Tag `batch-a-done` | DONE | `git tag --list` shows `batch-a-done 86c416f` |
| App zip backup + SHA-256 | DONE | table above |
| SPEC_V2 zip backup + SHA-256 | DONE | table above |
| `adb devices` | DONE | `RZ8N824RNGF device` |
| Phone free storage | DONE | 1.2 GB available; low-storage warning recorded |
| Asset inventory | DONE | `docs\ASSET_INVENTORY.md` |
| Baseline commit | DONE | `batch A2: baseline` |

## Next move (STEP 1 — spec and plan)

1. Record CR-35 to CR-46 in `SPEC_V2\12_CHANGE_REQUESTS.md`; update affected screen specs, dock, facets, companions, tokens tab and settings audit; recompute counts; commit the spec.
2. Write `docs\BATCH_A2_PLAN.md` with M1–M8 and visual references.
3. Start M1: CR-35, CR-36, CR-38.

## Working tree

STEP 0 docs are committed. Captures and `build_logs\` remain uncommitted by design.
