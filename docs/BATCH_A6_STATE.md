# Batch A6 — state

**Updated:** 6 December 2026
**Task:** Batch A6 — connect Movies & Series to the TMDB API (metadata and images only).
**Position:** STEP 0 — safety and position. STEP 1 (specs/plan) next; no feature code yet.
**Starting commit:** `c41f541` (Batch A5 close-out), tag `batch-a6-start`.
**Stop rule:** if context runs low, finish the current milestone, commit, record the exact position
here and stop. Batch B is not started.

## Safety

| Item | Value |
|---|---|
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a6_20261206.zip` |
| Backup size | 146,196,480 B |
| Backup SHA-256 | `9E72DBF1A54895DA2E28BDDCDEC3BD3FD921933FEDA4F47F078D73C6223AAC62` |
| Backup exclusions | `build/`, `.dart_tool/`, `build_logs/`, `env/`, keystores and `key.properties` |
| Start tag | `batch-a6-start` on `c41f541` |
| Worktree at start | clean apart from the untracked local `env/` secret folder |
| Device | Samsung SM-A217F `RZ8N824RNGF` connected and authorised |

## TMDB credentials

`env/dev.json` is **absent**. The only file under `env/` has a nonstandard name and was listed but
never opened; it is now ignored and must not be read, copied or committed. The real token was not
available to this run, so:

- all TMDB request/response work is developed and tested with a fake HTTP client and hand-written
  fixtures;
- the app must fall back to the existing SAMPLE catalogue exactly as before;
- live-device TMDB checks and the token-backed release build are **NEEDS-FILE**;
- `env/dev.example.json` contains only a placeholder.

`git check-ignore` proves `env/dev.json` is ignored. The token, if supplied later, must live at
`env/dev.json` and is injected only through
`--dart-define-from-file=env/dev.json`.

## TMDB attribution assets

`D:\MOVEXA\user_assets\tmdb_logo\` contains one user-provided SVG
(`blue_square_2-d537fb228cf3ded904ef09b136fe3fec72548ebc1fea3fbbd1ad9e36364db38b.svg`,
2,577 B). It will be bundled unmodified only if the Flutter SVG path can render it; otherwise the
text notice ships and the logo is a NEEDS-FILE. No logo is drawn or recoloured.

## Next

1. STEP 1: record CR-73–CR-76 in `SPEC_V2\12_CHANGE_REQUESTS.md`, update affected specs and
   decisions, write `docs\BATCH_A6_PLAN.md` with visual references, commit the spec.
2. M1 CR-73 data layer, then M2 CR-74 wiring, M3 CR-75 details, M4 CR-76 attribution/settings.
3. Each milestone: `flutter analyze` 0, full tests green, debug APK green, commit and update this
   file.
4. STEP 3: device pass (SAMPLE fallback unless the token file is fixed), report and handoff.
