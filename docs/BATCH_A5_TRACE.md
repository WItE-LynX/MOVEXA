# Batch A5 — trace

**Date:** 6 December 2026
**Task:** Batch A5 brief plus the owner's live decisions.
**Start:** `2d198d8` (A4 close-out), tag `batch-a5-start`.
**Status:** M1 and M2 implemented and committed; spec record committed; STEP 3 device/build
evidence is filled in below when the run completes. Batch B is not started.

## Commit trail

| Repo | Commit | Subject | Contents |
|---|---|---|---|
| App | `a62fb79` | `batch A5: fully free, Sources shell and streaming restore` | 156 files: token/Premium removal, Sources S16, streaming restore, assets, tests, docs, companion metadata |
| Spec | `e74b35e` | `batch A5: record CR-71 to CR-72, archive token spec and restore Sources/streaming spec` | CR-71/72, D-TOK-68–72, S16/S52/S91 status, archived economy spec, register counts |
| Spec | `06501c5` | `batch A5: update dock and design system for free product and Sources` | S43 and 04 design-system A5 addenda |
| Spec | `9fbac17` | `batch A5: purge paid gates from active screen specs` | S02/S04/S07/S29/S31/S37–S40/S43/S62/S63/S77/S85/S88 free-product updates |

Archives:

- Token/Premium: tag/branch `archive-tokens-premium-2026-12-06`; zip
  `D:\MOVEXA_BACKUPS\archive_tokens_premium\tokens_premium_2026-12-06.zip`,
  SHA-256 `163FE4FE8E5C0491A528DD694F16E32AD773E479B0D0744FF15A2106F39FD4D6`.
- Streaming: tag/branch `archive-streaming-services-2026-12-04` at `6170a75`; zip
  `D:\MOVEXA_BACKUPS\archive_streaming_services\streaming_services_2026-12-04.zip`,
  SHA-256 `1BC5E1E1C7B99ED06631C226B7DC2DD42E5ED73E6D6401D2E935258A0868EA9A`.
- Source safety snapshot: `D:\MOVEXA_BACKUPS\app_source_batch_a5_20261206.zip`,
  SHA-256 `1FEC2F130771802A0FE555E971A412CFAFF8F94A924E239139C5DC47AA3BAC44`.
- WIP capture: `build_logs\a5_step0_wip_status.txt`, `build_logs\a5_step0_wip_diff.patch`.

## What changed

### M1 — MOVEXA is fully free (CR-71)

- Deleted `lib/core/tokens/token_service.dart` and `lib/features/premium/tokens_premium_screen.dart`.
- Removed the Tokens dock tab, balance badge, S74 route, Profile “Premium subscription” and
  “Tokens & Premium” rows, Settings/onboarding/pair-TV/preferences claims, prices, locks and
  reward copy.
- All 143 companions are free; Osage-chan remains default. The companion generator now emits
  `Included`/`Default` states with no price. Asset packages are byte-identical.
- `_dropRetiredTokenKeys()` removes old local token/premium keys once on upgrade; backup/restore
  ignores absent/unknown keys and never revives a balance.
- No ad, billing or payment SDK; no price, purchase, redeem or invite surface remains.

### M2 — Sources shell + streaming restore (CR-72)

- `lib/features/sources/sources_screen.dart`: “Sources” header, filter/sort and search actions,
  Streaming/Manga/Novel pill tabs, “Search sources”, PINNED header and the empty state
  “More ways to add your own sources are coming.”; no install, catalogue, scraper, resolver,
  network install or local player.
- Dock is Home, My List, Sources, Profile plus the round section switcher. Sources uses the same
  glass chrome.
- Streaming restored from the archive: Home row above Continue and outside the nine content rails,
  Movies & Series only, See All copy “Browsing only. Titles still play through your own source”,
  S52 streaming services, S91 provider pages, Customise Home entry and settings.
- 95 bundled logo files (94 PNGs + `manifest.json`) match the archive zip byte-for-byte; indexed
  as user-provided. Five providers without a file use the neutral initial tile.
- Provider catalogues are sample data; a `SAMPLE` `MetaPill` keyed `provider-sample-badge` appears
  only under `kDebugMode` (debug builds); profile and release omit it.

### Specs and docs

- `SPEC_V2/12_CHANGE_REQUESTS.md`: CR-71/CR-72 with acceptance notes.
- `SPEC_V2/00_DECISIONS_LOCKED.md`: economy marked historical; D-TOK-68–D-TOK-72; register
  91 files / 82 active / 9 archived / 19 new.
- `SPEC_V2/archive/10_TOKEN_PREMIUM_SPEC_ARCHIVED.md`: archived economy spec with banner.
- `SPEC_V2/02_SCREEN_SPECS/S74_Tokens_and_Premium.md`: archived banner; no route.
- S16 active again; S52/S91 restored; S43/04 dock and design-system A5 addenda; active S02/S04/
  S07/S29/S31/S37–S40/S62/S63/S77/S85/S88 purged of current paid gates.
- `docs\ARCHIVED_FEATURES.md`, `docs\ASSET_INDEX.md`, `docs\BATCH_A5_STATE.md`,
  `docs\BATCH_A5_PLAN.md`, `docs\BATCH_A5_DECISIONS.md`, `docs\BATCH_B_NOTES.md`.

## Verification evidence

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | **0 issues** (final re-run, 6 Dec) | `build_logs\a5_final_analyze.txt` |
| `flutter test` | **405 passed** | `build_logs\a5_final_tests.txt` |
| Targeted A5 widget tests | 17 passed (Sources shell + streaming/SAMPLE) | `batch_a4_m1_test.dart`, `batch_a2_m5_test.dart` |
| Companion assets | **143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra** | generator `--check` |
| Token/Premium scan (lib/test) | 0 paid-surface hits; only official provider names “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” | `build_logs\a5_final_scans.txt` |
| Ad/payment SDK scan | none in `pubspec.yaml` | `build_logs\a5_scans.txt` |
| Secrets/keystores | none in the tree; `C:\MOVEXA_KEYS` untouched | `build_logs\a5_scans.txt` |
| Network allowlist | unchanged (AniList + YouTube hosts); AniList still disabled | `lib/core/network/network_allowlist.dart` |
| Sources install mechanism | none | `build_logs\a5_scans.txt` |
| Spec paid-gate scan | active specs carry A5 supersede banners/addenda; archived S66–S71/S74 retain history | `build_logs\a5_spec_token_scan2.txt` |
| Profile APK | **176,278,677 B**, SHA-256 `C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97` | `build_logs\a5_build_profile.txt` |
| Release split APKs | arm64 **93,921,241 B**, SHA-256 `0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222`; armeabi-v7a **91,514,097 B**; x86_64 **95,444,597 B** | `build_logs\a5_build_release_split.txt` |
| Device pass | **11 PASS, 4 PARTIAL, 1 BLOCKED**; profile APK exercised, no crash/ANR; release install and three toggles blocked when USB disconnected | `docs\BATCH_A5_DEVICE_CHECKS.md` |

## Notes

- “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” are official provider names in sample
  data; they are not MOVEXA entitlements (A5-D13).
- No Batch B work, source installer, local-video player, AniList enablement or network change is
  included.
