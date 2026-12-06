# Batch A5 — state

**Updated:** 6 December 2026
**Task:** Batch A5 brief (conversation) plus the owner's live decisions.
**Position:** STEP 0–4 complete. M1 (fully free) and M2 (Sources + streaming restore) are committed;
specs, archives, builds, device checks and close-out docs are recorded. The device pass is
**15 PASS / 1 PARTIAL / 0 BLOCKED** after the resume pass; the remaining PARTIAL is the
reduce-motion/Performance-mode toggle check. **Batch B is not started.**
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
  streaming asset verification. The partial CR-72 tree was preserved and the batch resumed from
  STEP 0.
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
  `SPEC_V2/archive/10_TOKEN_PREMIUM_SPEC_ARCHIVED.md`; S74 carries an ARCHIVED banner; S16/S52/S91
  restored; S43 and `04` carry A5 dock/design addenda; active screen specs were purged of current
  paid gates; streaming and token archives recorded in `docs\ARCHIVED_FEATURES.md`; streaming
  assets in `docs\ASSET_INDEX.md`.
- **STEP 3:** profile APK and split-per-ABI release APKs built and hashed; profile APK exercised on
  the Samsung SM-A217F over the `DEVICE_TEST_41` whitelist. See `docs\BATCH_A5_DEVICE_CHECKS.md`.
- **STEP 4:** `docs\BATCH_A5_TRACE.md`, `docs\BATCH_A5_REPORT.md`, this state file and
  `docs\SESSION_HANDOFF.md` updated; close-out commit and `batch-a5-complete` tag created on top of
  the A5 commits. Batch B not started.

## Commits

| Repo | Commit | Subject |
|---|---|---|
| App | `a62fb79` | `batch A5: fully free, Sources shell and streaming restore` |
| App | close-out commit | `batch A5: close out builds, device pass and docs` |
| Spec | `e74b35e` | `batch A5: record CR-71 to CR-72, archive token spec and restore Sources/streaming spec` |
| Spec | `06501c5` | `batch A5: update dock and design system for free product and Sources` |
| Spec | `9fbac17` | `batch A5: purge paid gates from active screen specs` |
| Spec | close-out commit | `batch A5: correct SAMPLE visibility note on provider spec` |

## Gates

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | **0 issues** (final re-run, 6 Dec) | `build_logs\a5_final_analyze.txt` |
| `flutter test` | full suite **405 passed** after the generator sync | `build_logs\a5_final_tests.txt` |
| Companion bytes | OK — 143 / 2,422 frames / 53,547,587 B / 0 mismatched | generator `--check` |
| Static scans (token/Premium/paid SDK/secrets) | clean; only official provider names “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” remain | `build_logs\a5_final_scans.txt` |
| Profile APK | **176,278,677 B**, SHA-256 `C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97` | `build_logs\a5_build_profile.txt` |
| Split release APKs | arm64 **93,921,241 B**, SHA-256 `0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222`; v7a 91,514,097 B; x86_64 95,444,597 B | `build_logs\a5_build_release_split.txt` |
| Device pass | **15 PASS / 1 PARTIAL / 0 BLOCKED** — profile and arm64 release run, no crash/ANR; only the reduce-motion/Performance-mode toggle remains PARTIAL | `docs\BATCH_A5_DEVICE_CHECKS.md` |
| Paid-surface behaviour | dock = Home / My List / Sources / Profile; Sources empty shell; streaming row and See All copy observed | device captures |

## Device gaps (honest status)

1. ~~Release APK not installed; release SAMPLE absence has static/unit evidence only.~~ Closed on
   resume: the arm64 release was installed with `adb install -r`; Home, Settings, Privacy Centre and
   About were checked; no SAMPLE pill and no paid surface.
2. ~~Debug-build SAMPLE pill not photographed on device; asserted by `batch_a2_m5_test.dart`.~~
   Unchanged as a scope note: the pill is debug-only and remains covered by `batch_a2_m5_test.dart`;
   profile and release correctly omit it.
3. ~~Settings screen capture not taken before disconnect; source/test scan confirms no Tokens &
   Premium row and the streaming entry.~~ Closed: `tmdb_38_release_settings.png` shows no Tokens &
   Premium row and keeps the streaming entry.
4. Reduce motion and Performance mode were not toggled on this device; Appearance and App
   preferences were reached, but touch input on the long Settings list was unstable. Widget/unit
   coverage passes.

## Resume pass (6 December 2026)

- The phone reconnected. The rebuilt profile APK was installed with `adb install -r -d`; the rebuilt
  arm64 release with `adb install -r`. Both were built from the TMDB-fix HEAD with
  `--dart-define-from-file=env/dev.json`; the token was never read, printed, copied or committed.
- Release Home showed live TMDB rails and no SAMPLE pill (`tmdb_36_release_launch.png`,
  `tmdb_37_release_home.png`); Settings was captured (`tmdb_38_release_settings.png`); the About and
  Privacy Centre surfaces were checked. No crash or ANR was seen.
- Resume builds: profile 188,286,461 B, SHA-256
  `1A86D78A404CDFCB0F9449783A4622164CC0A05F1B43E53BDB28AEE665B644EF`; arm64 release 94,642,285 B,
  SHA-256 `56FA4ECAF305B2E543438153031ED486A226589066C3A6B1CE6CB650B29E56C9`. v7a and x86_64
  hashes are in `docs\BATCH_A5_DEVICE_CHECKS.md`.
- `/sdcard/MOVEXA_TEST/` and `/sdcard/a6_*.png` were deleted after the captures were pulled to
  `visual_ref\verify\a5` and `visual_ref\verify\a6` (not committed).

## Open / next

1. Toggle reduce motion and Performance mode on a device when the Settings list is responsive;
   widget/unit coverage already passes. This is the only remaining A5 PARTIAL.
2. Do not start Batch B. Accounts, source installation, local playback and real provider metadata
   stay in `docs\BATCH_B_NOTES.md`.
