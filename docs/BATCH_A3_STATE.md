# Batch A3 — state

**Updated:** 3 December 2026
**Task:** `D:\MOVEXA\prompts\batch a3 .md\TASK_ MOVEXA BATCH A3 (RESUME + NEW WORK.txt`
**Position:** STEP 0 and STEP 1 (CR-47 companions) complete. STEP 2 next.

## Baseline

| Item | Value |
|---|---|
| Starting commit | `d1db779` — `docs: record M8 CR-46 device evidence` |
| Start tag | `batch-a3-start` on `d1db779` |
| WIP commit | `4757c6d` — `batch A3: WIP companion port` |
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a3_20261203.zip` |
| Backup SHA-256 | `5DCAC1D46381DF9DAEE463C390F3D5E98A80C2E440984565F27FEC22A90AC7B9` |
| Device | `RZ8N824RNGF` (SM-A217F, Android 12, 720 × 1600, 60 Hz) — authorised |
| Phone storage | `/data` 52 G, 49 G used, **2.9 G free** (95 %) |
| Quality gates | `flutter analyze` 0 (`build_logs\a3_step0_analyze2.log`); `flutter test` 302 passed (`build_logs\a3_step0_test2.log`); debug APK not rebuilt in STEP 0 |
| Companion assets | 143 packages, 2,422 frames, 53,547,587 bytes, byte check 0 missing/mismatched/extra |

## STEP 0 repair (WIP commit)

The previous session stopped mid-port. `flutter analyze` reported 56 errors because the data
layer had dropped the token/lock fields while the three lock-aware screens and the old tests
still used them. Repaired toward CR-47 (task file wins over `COMPANION_PORT_FINDINGS.md`
item 8, see `docs/BATCH_A3_DECISIONS.md` A3-D01):

- restored `free` / `tokenPrice` on `CompanionSeed`;
- restored `CompanionUnlockResult`, `unlockedKey`, `isUnlocked`, `unlockedCount`,
  `activeIsUnlocked`, `unlock()` and the `unlocked` visibility guard in `CompanionLibrary`;
- regenerated the seed/map with Hitori free and 142 companions at 90 tokens;
- kept the new pose-label, blink-eye and frame-rect metadata;
- restored `longPress()` and legacy fall settling only for the STEP 0 green build (A3-D02);
- fixed a real custom-list id collision (`cl_<micros>_<n>`, A3-D03);
- updated `batch_a2_m6_test.dart` for the new 30 fps / roam-anywhere defaults.

## STEP 1 — CR-47 completion

- Runtime: new `companion_physics.dart` (2D drag/throw, friction 300, bounce 0.62,
  settle < 20, drag limit 760 × 0.55), `companion_effects.dart` (hearts/sparkles, capped),
  `companion_blink.dart` (0.13 s blink, 2.2–4.8 s wait).
- `companion_overlay.dart` rewritten: whole-safe-area roaming, 550 ms hold pose panel with the
  required order and Dazai/Gojo label overrides, throw/bounce, effects, Hitori/Dazai blink
  overlays, per-frame used-rect centring, 96 px phone / 120 px desktop base, 30 fps cap
  (12 fps in Performance mode), root-navigator full-screen gallery, trailer hide suffix.
- Legacy `longPress()`/fall-to-flop removed (A3-D02). Settings > Companions options wired:
  presence, gallery, size, speed, roam anywhere, touch reactions, scope, idle, frame cap.
- Lock rule verified on device: 143 companions, **1 unlocked**, Hitori “Free”, every other card
  “90 tokens / Unlock · 90”; token balance 735. Mock ledger `companion.unlocked` was reset for
  this evidence; existing token history is kept.
- Gallery evidence: `cr47_a3_cr47_17_gallery_one_free.png`, `cr47_a3_cr47_12_gallery.png`.
  Pose panel: `cr47_a3_cr47_02d_pose_panel.png`. Roaming: `cr47_a3_cr47_08_roam_sheet.jpg`
  and `cr47_a3_roam.mp4`. Settings: `cr47_a3_cr47_11_settings_top.png`,
  `cr47_a3_cr47_14_settings_mid.png`, `cr47_a3_cr47_15_settings_fps.png`.
  Launch / Who’s watching hidden: `cr47_a3_cr47_18_launch.png`, `cr47_a3_reset_who.png`.
- APK impact: 53,547,587 B of companion assets (2,422 files) inside a 231,879,963 B debug APK
  (23.1 % uncompressed share). PSS debug samples: 334,758 KB with Hitori on Home vs
  344,807–390,018 KB with presence off; debug engine dominates, no measurable companion delta.
- `flutter analyze` 0; `flutter test` **314 passed**; generator `--check` OK
  (143 companions, 2,422 frames, 53,547,587 bytes, 0 missing/mismatched/extra).
- UNVERIFIED-ON-DEVICE: release-mode “Unlock with tokens, coming with accounts” copy (captured
  with the STEP 3 release build), and hide rules on player/reader/trailer (local picker is
  MANUAL per the device whitelist; policy covered by tests).

## Milestone position

| Area | Status | Evidence |
|---|---|---|
| Companion port (CR-47) | DONE | `8725137..HEAD`; 314 tests, analyze 0, generator check 143/2,422/53,547,587 B; device captures `D:\MOVEXA\visual_ref\verify\cr47_*`; debug APK 231,879,963 B; PSS on/off within debug noise |
| Batch A2 M1–M7 | DONE | `docs/BATCH_A2_STATE.md`; tests and device captures recorded there |
| Batch A2 M8 | PARTIAL | CR-46 fixes + 24 device captures; release build and final CR-45 tables open |
| Batch A2 STEP 3 | NOT STARTED | `BATCH_A2_DEVICE_CHECKS.md` not written |
| Batch A2 STEP 4 | NOT STARTED | `BATCH_A2_REPORT.md`, final scans, handoff refresh open |
| Batch A3 STEP 2 (CR-48...CR-53) | IN PROGRESS | M1 CR-48 DONE; M2...M6 open |
| Batch A3 STEP 3 | NOT STARTED | — |
| Batch A3 STEP 4 | NOT STARTED | — |

## Next

1. STEP 1: finish CR-47 per `docs/COMPANION_PORT_FINDINGS.md` and the CR-47 final rule
   (Hitori free, others locked), tests, debug APK, device captures, commit
   `batch A3: companions complete`.
2. STEP 2: SPEC_V2 CR-47…CR-53, `docs/BATCH_A3_PLAN.md`, then M1…M6.
3. STEP 3: CR-45 tables, release APK, `docs/BATCH_A3_DEVICE_CHECKS.md`, settings audit.
4. STEP 4: trace, report, handoff, scans.

## M1 — CR-48 AniList metadata (M1)

- Added `lib/core/network/network_allowlist.dart`, `connectivity_probe.dart`,
  `network_images.dart`; `lib/features/metadata/data/{metadata_transport,anilist_models,
  anilist_queries,anilist_client,metadata_cache,metadata_mapping,metadata_provider,
  anilist_provider,metadata_service}.dart`; `lib/core/ui/network_artwork.dart`.
- One HTTPS transport, POST to `graphql.anilist.co` only, host allowlist rejects cleartext,
  lookalike hosts, userinfo and non-443 ports. `INTERNET` was already declared; cleartext stays off.
- Typed mapping to `MediaTitle` with CR-38 origin rules, `averageScore/10`, HTML stripping,
  missing languages empty, AniList poster/banner/trailer fields, Kids Mode mature gate.
- Home (Anime/Manga/Novel) tries six aliased AniList rails then falls back to the local seed;
  Search merges AniList hits with local Movies & Series; Genres merges the AniList collection.
- Disk cache under the app cache directory with TTL 6 h lists / 24 h details / 7 days
  collections, 64 MB cap, stale-on-failure; in-flight dedupe, 30/min token bucket, 429
  `Retry-After`, 15 s timeout.
- Settings > Privacy Centre > Metadata and trailers: Online metadata, Load images,
  Autoplay trailers, Clear metadata cache with size, AniList attribution; About links to
  anilist.co through `url_launcher` (new pinned dependency 6.3.2, offline resolution).
- Tests: `test/batch_a3_cr48_test.dart` — allowlist, lib URL scan, manifest, mapping,
  origin rules, maturity, TTL, dedupe/cache, 429, home rails, settings persistence.
- UNVERIFIED-ON-DEVICE: live AniList rail/search rendering, real cache size, Wi-Fi-only policy.
