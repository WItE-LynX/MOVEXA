# Batch A5 — state

**Updated:** 6 December 2026
**Task:** Batch A5 brief (conversation) plus the owner's live decisions.
**Position:** STEP 0 complete; M1 (fully free) and M2 (Sources + streaming restore) implemented and
green in the working tree; docs/spec record in progress. No A5 commit exists yet; HEAD remains A4
close-out `2d198d8`. STEP 3 (release APKs, device pass) and STEP 4 (TRACE/REPORT/HANDOFF) are
pending. **Batch B is not started.**
**AniList:** still disabled. The network allowlist is unchanged.

## Baseline

| Item | Value |
|---|---|
| Starting commit | `2d198d8` — A4 close-out |
| Start tag | `batch-a5-start` on `2d198d8` |
| Working tree at start | partial CR-72 restore (streaming files, Sources shell, token removal) — preserved |
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a5_20261206.zip` |
| Backup SHA-256 | `1FEC2F130771802A0FE555E971A412CFAFF8F94A924E239139C5DC47AA3BAC44` |
| Backup size | 87,733,051 B |
| WIP capture | `build_logs\a5_step0_wip_status.txt`, `build_logs\a5_step0_wip_diff.patch` |
| Token/Premium archive | tag/branch `archive-tokens-premium-2026-12-06`; zip `D:\MOVEXA_BACKUPS\archive_tokens_premium\tokens_premium_2026-12-06.zip`, SHA-256 `163FE4FE8E5C0491A528DD694F16E32AD773E479B0D0744FF15A2106F39FD4D6` |
| Streaming archive | tag/branch `archive-streaming-services-2026-12-04` at `6170a75`; zip `D:\MOVEXA_BACKUPS\archive_streaming_services\streaming_services_2026-12-04.zip`, SHA-256 `1BC5E1E1C7B99ED06631C226B7DC2DD42E5ED73E6D6401D2E935258A0868EA9A` |
| Streaming assets | 95 bundled files verified byte-identical to the archive zip; 94 provider PNGs + `manifest.json` |
| Companion check | `143 companions, 2,422 frames, 53,547,587 bytes, 0 missing/mismatched/extra` |

## Done

- **STEP 0:** safety snapshot, `batch-a5-start` tag, WIP status/diff, token/Premium archive and
  streaming asset verification. No A5 commits, tags, docs or spec entries existed, so the partial
  CR-72 tree was preserved and the batch resumed from STEP 0.
- **M1 CR-71:** deleted `TokenService` and the S74 screen; removed the Tokens tab/badge, token
  routes, Profile Premium rows, Settings/onboarding/pair-TV/preferences claims, token unlocks,
  prices and locks. All 143 companions are free and Osage-chan is default. Old local token keys are
  dropped by a safe migration; backup/restore remains compatible. Token/premium archive + restore
  steps recorded.
- **M2 CR-72:** restored S16 Sources with the header, filter/search actions,
  Streaming/Manga/Novel tabs, “Search sources”, PINNED area and the empty state. Dock is Home,
  My List, Sources, Profile plus the round switcher. No repository/install/local-player feature.
  Restored streaming source/tests/specs/routes, the Home row above Continue and outside the nine
  content rails, See All, provider pages, Customise Home and settings. Provider pages show a
  debug-only `SAMPLE` pill. 95 bundled logo files indexed as user-provided.
- **Docs/spec:** CR-71/CR-72 in `SPEC_V2/12_CHANGE_REQUESTS.md`; D-TOK-68–D-TOK-72 in
  `00_DECISIONS_LOCKED.md`; token economy spec moved to
  `SPEC_V2/archive/10_TOKEN_PREMIUM_SPEC_ARCHIVED.md`; S74 carries an ARCHIVED banner; streaming and
  token archives recorded in `docs\ARCHIVED_FEATURES.md`; streaming assets in `docs\ASSET_INDEX.md`.
- `docs\BATCH_A5_PLAN.md`, `docs\BATCH_A5_DECISIONS.md` and `docs\BATCH_B_NOTES.md` written.

## Gates

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | 0 issues (after M2 and SAMPLE badge) | terminal run, 6 Dec |
| `flutter test` | full suite **405 passed** after the generator sync | `build_logs\a5_final_tests.txt` |
| Companion bytes | OK | generator `--check` |
| Static scans (token/Premium/paid SDK/secrets) | clean; only official “Paramount+ Premium” provider name remains | `build_logs\a5_scans.txt`, `build_logs\a5_premium_scan.txt` |
| Profile APK | pending | STEP 3 |
| Split release APKs | pending | STEP 3 |
| Device pass | pending | STEP 3 |

## Open / next

1. Commit the spec repository separately.
2. Commit M1/M2 app changes when the final full test is green.
3. Run static scans, profile APK and split-per-ABI release APKs; record size/SHA-256.
4. Device pass over the `DEVICE_TEST_41.MD` whitelist, adapted to A5; write
   `docs\BATCH_A5_DEVICE_CHECKS.md`.
5. Write `docs\BATCH_A5_TRACE.md`, `docs\BATCH_A5_REPORT.md` and update `docs\SESSION_HANDOFF.md`.
6. Stop before Batch B.
