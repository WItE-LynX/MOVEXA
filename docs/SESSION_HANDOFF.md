# MOVEXA — session handoff

**Updated:** 5 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A4 — CR-54 through CR-63, STEP 0–4.
**Stop reason:** Batch A4 code, docs and builds are complete through STEP 4. The
phone connected on 5 December; the profile build was exercised and the arm64
release build installed at 21:30. The final-build device pass is partial, not
BLOCKED. Batch B is **not started** (per task).

## Position

| Step | Status |
|---|---|
| STEP 0 baseline, backup, tag | DONE — `a464c53`, tag `batch-a4-start`; backup SHA-256 `43749E6B5CA1CA124F690132E92E41C5547461170408A425E93BF184648BAD25` |
| STEP 1 specs, plan, decisions | DONE — `98aab6a`, `6170a75`, `42b0301` |
| M1 CR-55 dock + CR-56 archive/removal | DONE — `8037926` |
| M2 CR-63(c) first performance pass | DONE — `39baa4c` |
| M3 CR-57/58/59 rails and See All | DONE — `ba98628` |
| M4 CR-60 filters | DONE — `be1dc40` |
| M5 CR-54 companions | DONE — `daa5d68` |
| M6 CR-61/62 tokens, likes, notifications | DONE — `54aca78`; spec `23bfb6e` |
| M7 CR-63 final aesthetic/performance | DONE — `2f742d1` |
| STEP 3 device pass | **PARTIAL** — profile exercised at 411 dp (Home, reading tabs, My List, See All, filters); release installed; remaining items listed in the device checks |
| STEP 4 trace/report/handoff | DONE — this commit |
| Batch B | NOT STARTED |

Code head is `2f742d1`; the STEP 3/4 docs close-out commit sits on top.

## Owner override that changes the product

Live AniList is **off** (A4-D28). `lib/main.dart` leaves `MetadataService`
unconfigured, so Home, Search, Genres and details use the local placeholder
catalogue. Home renders the exact CR-57/CR-58 nine rails for Movies & Series,
Anime, Manga and Novels — order, labels and chips — with local gradient artwork.
The AniList code/queries/network allowlist remain in the tree for a later opt-in
but are never wired at runtime.

Settings copy still says metadata comes from AniList and the Online metadata
toggle has no visible network effect; that relabel/removal is a Batch B decision.

## Quality gates

| Gate | Result |
|---|---|
| `flutter analyze` | **0 issues** |
| `flutter test` | **407 passed** (`build_logs\a4_m7_full_tests3.txt`) |
| Companion generator | **143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra** |
| Settings audit | **54 WIRED, 0 WIRED-LATER, 29 REMOVED**; static test passes |
| Secrets / Firebase / keystores | None; `C:\MOVEXA_KEYS` untouched; debug signing only |
| Network | Allowlist unchanged: AniList hosts + official YouTube embed hosts; AniList currently unused by product Home |
| Provider/scraper/resolver/source system | None; playback is a user-picked local file; trailer is the official embed |
| Streaming services | Removed from product; archive tag/branch/zip exist and open |
| Deferred features | Not built or exposed; Sources tab stays removed |

## APKs

| APK | Bytes | SHA-256 |
|---|---:|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | **151,234,652** | `630FC10B369D0E8E4994C1248FC78ED3B75DF392680B2BFE76B102F45A7F9666` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | **92,673,629** | `1B57C91961429FE79D35B9E7723250156322C8CE4679FFB0F9E2E9450E16B17B` |
| Release armeabi-v7a | 90,250,097 | built |
| Release x86_64 | 94,196,985 | built |

Release delta vs A3: −1,778,361 B (−1.9 %). Profile delta: −24,452,606 B
(−13.9 %). Companion payload is 57.8 % of the release APK.

## Device run

**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi, 60 Hz. Attached on 5 Dec at 20:39.

Final-build evidence: `build_logs\a4_install_check.png` (profile picker),
`a4_final_home4.png` (Home rails/chips, collapsed dock), `a4_final_anime2.png`,
`a4_final_manga.png`, `a4_final_novels.png`, `a4_check_mylist.png`,
`a4_seeall_pane.png` (411 dp two-pane See All), `a4_seeall_final.png` (no-chip
grid), `a4_filters_final.png` and `a4_filter_applied2.png` (live count 103→24).
The arm64 release APK was installed at 21:30; its read-only Tokens/likes/
notifications/Kids states were not reopened.

Still MANUAL: file picker/playback, trailer audio, airplane mode, system
reduce-motion timing, physical 360 dp and 1080 × 2256 layouts.

## Performance (profile, 60 Hz, budget 16.67 ms)

AniList-off local profile build:

| Scenario | Janky | p90 | Frames |
|---|---:|---:|---:|
| Home steady scroll | 2.0 % | 14.84 ms | 306 |
| Home first pass | 17.4 % | 19.95 ms | 304 |
| Home rapid reversal | 5.3 % | 15.42 ms | 300 |
| My List | 3.3–5.6 % | 15.67–16.18 ms | 301–302 |

A3 baseline Home median was 3.3 % / p90 14.16 ms; its worst window was 25.7 %.
The cold A4 first pass is still above 15 %. See All, title and forward route
settle were not re-measured.

Final-build device sample (profile): best Home **3.6 % / p90 15.12 ms** (304
frames); first pass 29.0 % / 29.93 ms; second window 24.6 % / 23.94 ms; five
slow swipes 49.8 % / 36.56 ms; My List 11-frame transition 100 % / 73.73 ms.
PSS **161,967 KB**. Only the best Home window met the target on the device; the
phone was at 15–18 % battery and ADB input injection adds load.

## Status summary

- Trace: **18 DONE, 3 PARTIAL, 0 UNVERIFIED-ON-DEVICE, 0 NEEDS-FILE, 0
  BLOCKED**.
- PARTIAL: CR-54e (no final-build frame sequence), CR-63c performance coverage
  and the A3 Home performance leftover.
- Screens without a verified visual reference: **S74, S85, S87, S88**; S91 is
  archived. Built from spec/kit and flagged.
- The dock is Home · My List · Tokens · Profile, plus the round switcher.

## What the user must provide or decide

1. **Batch B accounts/backend** for identity, sync, notification delivery, real
   like/comment counts and the server-authoritative token ledger.
2. **Ad provider and consent** for the rewarded-ad card; Kids Mode stays clean.
3. **Real Now Playing data**; current ordering is a labelled sample.
4. **Movies & Series metadata provider**, and whether AniList should ever be
   re-enabled.
5. **AniList terms** and **YouTube embed privacy notice** before distribution.
6. **Companion art rights** and the package choice for Osage/Hitori.
7. Confirm the daily/invite/token values, Length thresholds, “Official links”
   treatment, and whether to delete the dormant AniList code/copy/assets.

## Next session — exact steps

1. **Do not start Batch B** unless explicitly asked.
2. Confirm `RZ8N824RNGF` is authorised with `adb devices -l`; the arm64 release
   build is installed.
3. Check the release “coming with accounts” states, the like heart without a
   demo count, the empty notifications inbox, and Kids Mode.
4. Re-run See All at 360 dp and 1080×2256; check the Filters badge and active
   chips after Apply.
5. Re-run the companion hold menu/effects and the dock collapse on My List,
   Search, title and Settings.
6. Measure See All, title and forward route settle with `MOVEXA_FRAMES`.
7. Pull and delete `/sdcard/MOVEXA_TEST/*`; keep captures out of git.
8. Update the device-check statuses and this handoff; commit and stop.

## Key files

- `docs/BATCH_A4_STATE.md` — milestone hashes, builds, exact resume position.
- `docs/BATCH_A4_TRACE.md` — requirement-by-requirement status.
- `docs/BATCH_A4_REPORT.md` — summary, performance, APKs, deviations, ASK.
- `docs/BATCH_A4_DEVICE_CHECKS.md` — device checklist and partial final-build evidence.
- `docs/BATCH_A4_DECISIONS.md` — A4-D01–A4-D28.
- `docs/BATCH_A4_PLAN.md` — milestone plan.
- `docs/SETTINGS_AUDIT.md` — refreshed settings audit.
- `docs/ARCHIVED_FEATURES.md` — streaming archive restore steps.

## Rules that still apply

AniList is metadata only when re-enabled; no provider, scraper, resolver, source
system or stream extraction. HTTPS allowlist only; no secrets, Firebase,
keystores or `key.properties`; `C:\MOVEXA_KEYS` is never touched. The kit and
`user_assets` are read-only. The 143 companion packages must stay byte-identical.
Reduce motion and Performance mode must be respected. Never mark DONE without
evidence. Captures and `build_logs\` stay out of git. Batch B is not started.
