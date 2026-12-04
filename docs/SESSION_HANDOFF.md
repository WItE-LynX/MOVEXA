# MOVEXA — session handoff

**Updated:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\batch a3 .md\TASK_ MOVEXA BATCH A3 (RESUME + NEW WORK.txt`
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A3 — STEP 0 resume, CR-47 companions, CR-48–CR-53, Batch A2 leftovers,
device proof, trace, report and scans.
**Stop reason:** Batch A3 complete through STEP 4. Batch B is **not started** (per task).

## Position

| Step | Status |
|---|---|
| STEP 0 baseline, WIP repair, backup and tag | DONE — `d1db779`, tag `batch-a3-start`; backup SHA-256 `5DCAC1D46381DF9DAEE463C390F3D5E98A80C2E440984565F27FEC22A90AC7B9` |
| STEP 1 CR-47 companions | DONE — `4757c6d`, `ef44c1c`, `8725137` |
| STEP 2 CR-48–CR-53 | DONE — `6e899de`, `ac2681c`, `5e0fd03`, `dd0461d`, `c2cc60c`, `488d2c6`; live fixes `727bda9`, `482d27f`, `b51c09d` |
| STEP 3 CR-45, release build, device checks, settings audit | DONE — `docs/BATCH_A3_DEVICE_CHECKS.md`, release APK, extra profile pass, audit refresh |
| STEP 4 trace, report, handoff, scans | DONE — `docs/BATCH_A3_TRACE.md`, `docs/BATCH_A3_REPORT.md`, this file |
| Batch A2 M1–M8 | DONE — see `docs/BATCH_A2_STATE.md` |
| Batch A2 STEP 3 / STEP 4 | DONE — `docs/BATCH_A2_DEVICE_CHECKS.md`, `docs/BATCH_A2_REPORT.md` |
| Batch B | NOT STARTED |

Code head is `b51c09d` (`batch A3: parse AniList full names for live cast`);
the final docs close-out commit sits on top of `f5099ca` (WIP STEP 3–4 evidence).

## Quality gates

| Gate | Result |
|---|---|
| `flutter analyze` | **0 issues** — `build_logs\a3_resume_analyze.log` |
| `flutter test` | **364 passed** — `build_logs\a3_resume_test.log` (final run) |
| Companion generator | **143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra** |
| Settings audit | 52 WIRED, 0 WIRED-LATER, 28 REMOVED registry rows; A3 adds metadata, trailer and dance readers |
| Secrets / Firebase / keystores | None; `C:\MOVEXA_KEYS` untouched; debug signing only |
| Network | Only `graphql.anilist.co`, `anilist.co` / `*.anilist.co`, `www.youtube-nocookie.com`, `www.youtube.com`, `*.youtube.com`, `*.youtube-nocookie.com`, `i.ytimg.com`, `*.ytimg.com` |
| Provider/scraper/resolver/source system | None; playback is a user-picked local file; trailers are the official embed only |
| Deferred features | Not built or exposed; Sources tab stays removed |

## APKs

| APK | Bytes | SHA-256 |
|---|---:|---|
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | **94,451,990** | `B0BF80AA21FEF0A6CDD7E4C3636FDB4E48946DA9257691991C83A494A76C7696` |
| `build\app\outputs\flutter-apk\app-profile.apk` | **175,687,258** | `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05` |
| `build\app\outputs\flutter-apk\app-debug.apk` | **232,522,058** | `B14A7ADB92875629D0CF5B619E6424350FD5D41EA6579BC1AACF6FD5CCC30880` |

Release split siblings: armeabi-v7a 92,110,378 B, x86_64 95,975,346 B (same
Gradle run). The release APK grew by 63,737,248 B versus the last Batch A2
release; companion frames are 53,547,587 B and the dance is 4,367,620 B.

## Device run

**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi (≈411 × 860 dp), 60 Hz. Authorised and used.
**Builds:** profile APK for the recorder and captures; arm64 release APK
installed over it for the release pass. Debug signing, no keystore.
**Captures:** `D:\MOVEXA\visual_ref\verify\` and `build_logs\a3_*` (not committed).
**Cleanup:** `/sdcard/MOVEXA_TEST/` contains only temporary dumps/screenshots and
is removed at close.

Verified on device: 143-companion gallery (Hitori free, others 90 tokens, release
“Unlock with tokens, coming with accounts”), live Anime/Manga/Novel Home rails,
scoped/universal search, Genres, filter sheet counts and tri-state chips, title
hero poster→muted official trailer, Episodes/Cast/Relations/Details, live cast
after `b51c09d`, release “Comments open soon”, profile pencil/lift/dance/share
sheet, Privacy Centre cache clear, and the extra provider/Senpai/dock profiles.

MANUAL under the ADB whitelist: trailer audio output, file picker/playback,
airplane-mode fallback, system reduce-motion timing, physical 360 dp and
1080 × 2256 profile layouts, full Kids Mode Home pass.

## Performance (profile, 60 Hz, budget 16.67 ms)

| Scenario | Windows | p90 median (ms) | Janky median / max | Worst (ms) |
|---|---:|---:|---:|---:|
| Home scroll | 9 | 14.16 | 3.3 % / 25.7 % | 141.04 |
| My List | 6 | 13.93 | 3.6 % / 6.3 % | 62.07 |
| Search | 19 | 9.85 | 0.0 % / 6.3 % | 111.82 |
| Title detail | 2 | 14.43 | 5.2 % / 10.5 % | 191.67 |
| Profile + dance | 4 | 15.09 | 2.8 % / 4.0 % | 46.00 |
| Provider page | 2 | 13.27 | 3.2 % / 5.6 % | 65.92 |
| Senpai overlay | 3 | 12.82 | 4.3 % / 5.0 % | 89.49 |
| Dock collapse/expand | 4 | 15.72 | 4.5 % / 8.5 % | 33.25 |
| Home route settle | 1 | 17.83 | 11.5 % / 11.5 % | 160.04 |

Build p90 is 1.4–3.6 ms; raster dominates. Two single windows miss the 15 %
target: a 25.7 % AniList poster-decode spike on Home and a 25.3 % harsh
rapid-reversal stress window. The normal dock collapse is 4.5 % / 8.5 %.
Reported, not hidden. Release PSS: Home 173,615 KB, Profile 177,780 KB, Search
177,648 KB, title 178,468 KB. Release swipe: `build_logs\a3_rel_swipe.mp4`.

## Status summary

- CR-47–CR-53: **DONE** with tests and device evidence.
- Batch A2 CR-35–CR-46: **DONE**; A2 STEP 3/4 documents now written.
- Trace counts: **127 DONE, 7 TESTED, 1 PARTIAL, 0 UNVERIFIED, 0 NEEDS-FILE,
  0 BLOCKED, 1 N/A**.
- PARTIAL: physical three-size profile overlap (widget checks at 390 × 844 and
  360 × 640 pass; the phone is 411 × 860 dp). No product gap claimed fixed.
- The final dock is Home · My List · Tokens · Profile, plus the round profile
  switcher. Sources stays removed.

## What the user must provide or decide

1. **Batch B accounts/backend** for real comments, token balances and
   moderation. The app ships the release “Comments open soon” state and
   read-only token copy.
2. **Movies & Series metadata provider** — AniList has none. The local sample
   catalogue stays until you choose a provider (it will need its own key and
   terms).
3. **AniList terms** — verify the current API terms before distributing or
   monetising. The client is conservative (30 req/min, no login, no bulk
   catalogue download).
4. **YouTube embed privacy** — the embed uses `youtube-nocookie.com`, but
   YouTube can still receive device/network data. A privacy notice/consent
   decision is needed before release.
5. **Companion payload** — confirm 53.5 MB is acceptable, or approve the
   un-applied reduction proposal in `BATCH_A3_REPORT.md`.
6. **Dance source** — the supplied MP4 keyed cleanly. A cleaner animated
   WebP/APNG/WebM with alpha at ≥ 360 × 386 can replace it without code changes.
7. **Physical sizes** — a true 360 dp phone and a 1080 × 2256 device/capture, or
   accept the widget assertions.
8. **Hitori package** — only one Hitori package exists; no duplicate to choose.

## Next session — exact steps

1. **Do not start Batch B** unless the user explicitly asks for it.
2. If asked to continue A3 polish: read `docs/BATCH_A3_STATE.md`,
   `BATCH_A3_REPORT.md` and `BATCH_A3_TRACE.md` first; code head `b51c09d`.
3. If a device pass is requested: `adb devices -l` must show `RZ8N824RNGF`;
   install the release APK with `-r -d`; captures go only to
   `/sdcard/MOVEXA_TEST/`, then to `D:\MOVEXA\visual_ref\verify\`.
4. If APKs are rebuilt, update `BATCH_A3_REPORT.md` and this file with exact
   bytes and SHA-256.
5. Keep `build_logs\` and captures out of git; keep `C:\MOVEXA_KEYS` untouched.

## Key files

- `docs/BATCH_A3_TRACE.md` — 127-row requirement trace.
- `docs/BATCH_A3_REPORT.md` — final report, performance, APKs, deviations, ASK.
- `docs/BATCH_A3_DEVICE_CHECKS.md` — device checks and measured windows.
- `docs/BATCH_A3_STATE.md` — final state.
- `docs/BATCH_A3_DECISIONS.md` — A3-D01–A3-D21.
- `docs/BATCH_A2_REPORT.md` / `docs/BATCH_A2_DEVICE_CHECKS.md` — A2 close-out.
- `docs/SETTINGS_AUDIT.md`, `docs/DEPENDENCIES.md`, `docs/DESIGN_AUDIT.md`.

## Rules that still apply

AniList is metadata only; no provider, scraper, resolver, source system or
stream extraction. HTTPS allowlist only; no secrets, Firebase, keystores or
`key.properties`; `C:\MOVEXA_KEYS` is never touched. The kit and `user_assets`
are read-only. The 143 companion packages must stay byte-identical. Reduce
motion and Performance mode must be respected. Never mark DONE without
evidence. Captures and `build_logs\` stay out of git. Batch B is not started.
