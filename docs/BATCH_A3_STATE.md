# Batch A3 — state

**Updated:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\batch a3 .md\TASK_ MOVEXA BATCH A3 (RESUME + NEW WORK.txt`
**Position:** STEP 0–4 complete. CR-47–CR-53 built and verified; device release
pass, trace, report, handoff and scans finished. Batch B not started (per task).

## Baseline

| Item | Value |
|---|---|
| Starting commit | `d1db779` — `docs: record M8 CR-46 device evidence` |
| Start tag | `batch-a3-start` on `d1db779` |
| WIP commit | `4757c6d` — `batch A3: WIP companion port` |
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a3_20261203.zip` |
| Backup SHA-256 | `5DCAC1D46381DF9DAEE463C390F3D5E98A80C2E440984565F27FEC22A90AC7B9` |
| Device | `RZ8N824RNGF` (SM-A217F, Android 12, 720 × 1600, 60 Hz) — authorised; final extra profile pass on 4 Dec, release build restored as the last install |
| Phone storage | `/data` 54 G, 50.6 G used, **3.4 G free** (94 %) |
| Quality gates | `flutter analyze` 0 (`build_logs\a3_resume_analyze.log`); `flutter test` **364 passed** (`build_logs\a3_resume_test.log`); companion generator check 143 / 2,422 / 53,547,587 B |
| Release APK | `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` — 94,451,990 B, SHA-256 `B0BF80AA21FEF0A6CDD7E4C3636FDB4E48946DA9257691991C83A494A76C7696` |
| Profile APK | `build\app\outputs\flutter-apk\app-profile.apk` — 175,687,258 B, SHA-256 `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05` |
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
| Companion port (CR-47) | DONE | `8725137..HEAD`; 364 tests, analyze 0, generator check 143/2,422/53,547,587 B; device captures `D:\MOVEXA\visual_ref\verify\cr47_*`; debug APK 231,879,963 B; PSS on/off within debug noise |
| Batch A2 M1–M7 | DONE | `docs/BATCH_A2_STATE.md`; tests and device captures recorded there |
| Batch A2 M8 | DONE | CR-46 fixes + 24 device captures (`16ca61d`); release build and CR-45 tables now in `BATCH_A3_REPORT.md` / `BATCH_A3_DEVICE_CHECKS.md` |
| Batch A2 STEP 3 | DONE | `docs/BATCH_A2_DEVICE_CHECKS.md` compiled from the A2 captures plus the A3 extra profile pass |
| Batch A2 STEP 4 | DONE | `docs/BATCH_A2_REPORT.md`; scans and handoff refreshed in A3 |
| Batch A3 STEP 2 (CR-48...CR-53) | DONE | M1 `6e899de`; M2 `ac2681c`; M3 `5e0fd03`; M4 `dd0461d`; M5 `c2cc60c`; M6 `488d2c6`; live fixes `727bda9`, `482d27f`, `b51c09d`; 364 tests |
| Batch A3 STEP 3 | DONE | Final CR-45 tables; release APK 94,451,990 B; `BATCH_A3_DEVICE_CHECKS.md`; settings audit refreshed |
| Batch A3 STEP 4 | DONE | `BATCH_A3_TRACE.md` (127 DONE / 7 TESTED / 1 PARTIAL), `BATCH_A3_REPORT.md`, this state, `SESSION_HANDOFF.md`, scans |

## Final verification (4 December 2026)

- `flutter analyze` 0 (`build_logs\a3_resume_analyze.log`); `flutter test` 364
  passed (`build_logs\a3_resume_test.log`).
- Companion generator `--check`: 143 companions, 2,422 frames, 53,547,587 bytes,
  0 missing/mismatched/extra.
- Extra profile performance pass: provider page 3.2 % / p90 13.27, Senpai
  overlay 4.3 % / p90 12.82, dock collapse 4.5 % / p90 15.72, Home route settle
  11.5 % / p90 17.83; raw windows in `build_logs\a3_resume_perf_logcat2.txt`.
- Release APK 94,451,990 B / SHA-256 `B0BF80AA…C7696`; profile APK 175,687,258 B
  / SHA-256 `EE5B823E…8EF05`; debug APK 232,522,058 B.
- A2 close-out documents written: `BATCH_A2_DEVICE_CHECKS.md`,
  `BATCH_A2_REPORT.md`; A3 trace/report/handoff refreshed.

## Next

No Batch A3 work remains. Batch B is not started (per task). If a future session
needs the device, reconnect `RZ8N824RNGF`; the current final APK is the release
arm64 build above, and the extra performance evidence is in
`build_logs\a3_resume_perf_logcat2.txt`. Captures and `build_logs\` stay out of
git. The final scan list is in `BATCH_A3_TRACE.md` / `BATCH_A3_REPORT.md`.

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

## M2 — CR-49 filter sheet V2 (commit `ac2681c`)

- Two-panel filter sheet: tri-state genre facets (any/include/exclude), tag search,
  source/streaming-service facets, length and duration presets, quick presets, saved
  presets, per-page `presetKey`, removable active chips and a live Apply count.
- `test/batch_a3_cr49_test.dart` 7 passed; `flutter analyze` 0. 8 files, 826 insertions.
- Not yet device-captured (STEP 3).

## M3 — CR-50 hero trailer (commit `5e0fd03`)

- New `hero_trailer_policy.dart` (Kids Mode, autoplay Always / Wi-Fi only / Off, reduce
  motion, valid 11-character YouTube id), `title_hero_trailer.dart` (poster held 5 s,
  muted official embed, audio and full-screen controls, pauses when scrolled out, screen
  left or app backgrounded), `trailer_embed.dart` (allowlisted WebView on Android,
  `youtube-nocookie.com` base, navigation delegate allows only official YouTube hosts,
  `IgnorePointer` keeps page scrolling), rewritten `trailer_screen.dart` full-screen
  wrapper; `ConnectivityProbe.isOnline()` and allowlist helpers expanded.
- Autoplay default changed to `TrailerAutoplayPolicy.always` per CR-50; CR-48 assertion
  updated. `webview_flutter ^4.9.0` resolved offline (`webview_flutter_android 3.16.9`).
- `test/batch_a3_cr50_test.dart` 8 passed; targeted `phase4_m5_test.dart` passed.
- UNVERIFIED-ON-DEVICE: live embed playback, poster 5 s hold, audio/full-screen toggles,
  pause on tab/screen leave, release fallback poster.

## M4 — CR-51 title sections V2 (commit `dd0461d`)

- `title_detail_screen.dart` loads the `TitleMetadataBundle` for `anilist-*` ids with a
  loading bar, stale-cache copy and Retry; local catalogue stays fully offline.
- Episodes/Chapters tab: season chips derived from SEQUEL/PREQUEL/SIDE_STORY/ALTERNATIVE/
  SPIN_OFF/PARENT relations, language selector linked to the Content language setting,
  real `streamingEpisodes` thumbnails/titles/sites, derived numbering labelled as such,
  air date from `nextAiringEpisode` and duration where known, progress bar from the local
  store, sort ascending/descending, next-unwatched jump, expandable per-row details,
  12-row lazy loading, and chapter lists that open the existing readers.
- Cast tab: character/VA/role cards, voice-language selector when several languages
  exist, staff chips, "See all" bottom sheet.
- Relations: labelled horizontal relation cards plus recommendations rail.
- Details: format, status, counts, duration, dates, season/year, studio, source, country,
  genres, audio/subtitles when local, rank, score, popularity, favourites, synonyms,
  collapsible spoiler tags, official HTTPS links opened externally, AniList footer.
- `AniListMedia.type` added to the typed model/query; `contentTypeForAniListMedia`
  maps MANGA/NOVEL relations to the right detail type.
- `test/batch_a3_cr51_test.dart` 8 passed; `flutter analyze` 0; full suite 354 passed.
- UNVERIFIED-ON-DEVICE: live episode/cast/relation data, thumbnails, cache-offline path.

## M5 — CR-52 comments (commit `c2cc60c`)

- `lib/features/comments/` models, `CommentsRepository`, `LocalDemoCommentsRepository`,
  `CommentsSection`: one thread per title, count, Top/Newest, 500-character composer with
  counter + spoiler toggle + local profanity filter, cards with like/reply one level/
  report/copy/spoiler blur, Read more, Load more, empty/loading/error states.
- Demo data only when `kDebugMode || kProfileMode`; release returns the designed
  "Comments open soon" state with no fake comments; Kids Mode hides the section.
- `test/batch_a3_cr52_test.dart` 6 passed; included in the 354-test full suite.
- SPEC_V2 records the Batch B moderation needs (rate limit, report flow, block user,
  spam/profanity, author deletion).
- UNVERIFIED-ON-DEVICE: release "Comments open soon" capture (STEP 3).

## M6 — CR-53 profile V2 and share line (code + tests)

- Pencil badge under the avatar; avatar and identity block lift an extra 3.5 % of
  screen height on top of CR-31's 5 % (A3-D18); banner height/picture/fade untouched.
- Dance asset generated locally from `user_assets/dance/ff5869c0303a712c66f843055ef933b9_720w.mp4`
  with the bundled imageio ffmpeg: crop 560x600 at (80,360), chroma-key `#17FF06`,
  12 fps, 360x386, 240 lossy WebP frames, **4,367,620 B** (budget 8 MB).
- `ProfileDance` keeps one controller, `RepaintBoundary`, only three decoded frames
  (current + two ahead), pauses with `TickerMode`, app lifecycle, Reduce motion,
  Performance mode or the new Settings > Appearance > Profile dance animation toggle;
  shows frame 60 as the still.
- `AppStrings.shareLine` / `sharePayload`; share chip uses a small `ACTION_SEND`
  method channel (no share_plus needed) and falls back to clipboard + SnackBar.
- `test/batch_a3_cr53_test.dart` 6 passed; CR-53 lift/overlap covered at 390x844 and
  360x640 in `test/batch_a_m3_test.dart`.
- UNVERIFIED-ON-DEVICE: dance playback smoothness, share sheet, three-size overlap look.
