# Batch A3 — report

**Date:** 4 December 2026
**Task:** `D:\MOVEXA\prompts\batch a3 .md\TASK_ MOVEXA BATCH A3 (RESUME + NEW WORK.txt`
**Baseline:** `d1db779` (tag `batch-a3-start`), backup
`D:\MOVEXA_BACKUPS\app_source_batch_a3_20261203.zip` (SHA-256
`5DCAC1D46381DF9DAEE463C390F3D5E98A80C2E440984565F27FEC22A90AC7B9`).
**Final commit:** after the report/handoff commit; code head before docs is
`b51c09d`.

## What shipped

Batch A3 finished the companion port and delivered CR-47 through CR-53 on top of
Batch A2:

- **CR-47 companions**: full-safe-area roaming, 2D throw/bounce, hold-pose
  labels, hearts/sparkles, blink eye boxes, per-frame centring, 96/120 px sizes,
  overlay gallery, all Settings options, 30 fps cap, release lock copy.
  Hitori Gotou is the only free companion; the other 142 cost 90 tokens.
- **CR-48 AniList**: typed GraphQL client, batched rails, pagination, dedupe,
  400 ms search debounce, token bucket + Retry-After, disk cache with 6 h/24 h/
  7 d TTLs and 64 MB cap, mapping with CR-38 origin rules, live Anime/Manga/
  Novel Home, scoped/universal search, genres, Kids Mode and Privacy Centre.
- **CR-49 filters V2**: live Apply count, tri-state genres, presets, saved
  presets, year range, count/duration/source/demographic/colour facets, active
  chips and per-page session persistence.
- **CR-50 hero trailer**: poster for 5 s, then the official muted YouTube embed;
  audio and full-screen buttons; one instance; pause rules; reduce-motion/Kids/
  Autoplay Off fallbacks; Always/Wi-Fi only/Off setting.
- **CR-51 sections V2**: Episodes/Chapters, Cast, Relations, Details, Comments;
  derived numbering, sort, next unwatched, expandable rows, live cast with VA
  languages and See all, relation labels, recommendations, full details with
  spoiler reveal and official links, cached offline path.
- **CR-52 comments**: one thread per title, demo repository in debug/profile,
  full composer/card/state UI, release “Comments open soon”, Batch B moderation
  spec.
- **CR-53 profile V2**: pencil badge, 3.5 % extra lift, character-only 20 s
  transparent dance (4,367,620 B), still-frame fallbacks, Appearance toggle,
  exact share line and system share text.

## Verification

- `flutter analyze`: **0 issues** (final run after the live cast fix).
- `flutter test`: **364 passed** (full suite, `build_logs/a3_step4_full_tests.log`).
- Companion generator: **143 companions, 2,422 frames, 53,547,587 bytes, 0
  missing/mismatched/extra** (`--check`).
- Device: Samsung SM-A217F `RZ8N824RNGF`, Android 12, 720 × 1600, 280 dpi.
- Release arm64 installed over the profile build; release Home, Universal
  Search, hero trailer, comments, locked companion copy and PSS captured.
- One live bug found on device and fixed: AniList character/staff names arrive
  as `name { full }`; the parser originally read only romaji/english/native, so
  live Cast fell back to the local sample. `b51c09d` parses `full` and adds a
  parser test; the rebuilt release shows `Cast · 12`, `Voice · all`, live VAs
  and staff.
- One navigation bug found and fixed: a live Home title id was not in the local
  catalogue, so the old handler pushed the S29 route placeholder. `482d27f`
  builds a synthetic `CatalogueEntry` and opens the real detail screen.

## Performance

Profile build with the `MOVEXA_FRAMES` recorder, 60 Hz (budget 16.67 ms).
44 parsed windows; medians across the captured 5 s windows.

| Scenario | Windows | Frames | p90 median / max (ms) | Janky median / max | Worst (ms) | PSS |
|---|---:|---:|---:|---:|---:|---:|
| Home (`tab-home`) | 9 | 2,459 | 14.16 / 26.56 | 3.3 % / 25.7 % | 141.04 | 176,227 KB |
| My List (`tab-myList`) | 6 | 1,452 | 13.93 / 14.87 | 3.6 % / 6.3 % | 62.07 | — |
| Search (`s05Search`) | 19 | 5,444 | 9.85 / 14.67 | 0.0 % / 6.3 % | 111.82 | 175,454 KB |
| Title detail (`s29`) | 2 | 431 | 14.43 / 16.79 | 5.2 % / 10.5 % | 191.67 | 190,909 KB |
| Profile + dance (`tab-profile`) | 4 | 948 | 15.09 / 15.58 | 2.8 % / 4.0 % | 46.00 | 212,527 KB |
| Shell / route transitions | 4 | 943 | 11.62 / 13.23 | 1.3 % / 5.9 % | 72.87 | — |

The first Home window after launch carries the feed/image decode spike (25.7 %
janky, 141 ms worst); steady-state Home windows are 2.9–7.3 %. The title-detail
191 ms worst frame is the first AniList/artwork layout after opening the screen.
All steady-state windows are below the 15 % janky target; the first-window spike
is reported, not hidden.

Release PSS (`dumpsys meminfo`, `TOTAL PSS`):

| Screen | Release PSS |
|---|---:|
| Home | 173,615 KB |
| Profile + dance | 177,780 KB |
| Search | 177,648 KB |
| Title detail | 178,468 KB |

A 9 s release Home swipe is recorded in `build_logs\a3_rel_swipe.mp4`
(3,328,150 B). Captures stay outside git.

## APK sizes

| Build | Path | Bytes | SHA-256 |
|---|---|---:|---|
| Release arm64 | `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | **94,451,990** | `B0BF80AA21FEF0A6CDD7E4C3636FDB4E48946DA9257691991C83A494A76C7696` |
| Profile (evidence) | `build\app\outputs\flutter-apk\app-profile.apk` | **175,687,258** | `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05` |

Release split siblings: armeabi-v7a **92,110,378 B**, x86_64 **95,975,346 B**
from the same Gradle run; arm64 is the installed device build.

Size impact versus the last Batch A2 release (30,714,742 B): **+63,737,248 B**.
Attribution: companion frames **53,547,587 B**, profile dance **4,367,620 B**
(57.9 MB combined), the official-embed WebView/url_launcher plugins and the
metadata/UI code for the rest. The debug APK is 232.5 MB because it carries the
same assets plus the debug engine.

If the companion payload becomes a store constraint, the un-applied proposal is
to cut the 21 clips to fewer frames/fps, keep only the active companion's frames
in memory and ship the gallery previews separately; no reduction was applied
because 53.5 MB was accepted in Batch A2.

## Deviations and judgement calls

All are in `docs\BATCH_A3_DECISIONS.md` (A3-D01–A3-D21). The important ones:

- **A3-D01**: Hitori is the one free companion; the older “all free” port note
  was overruled by the final task text.
- **A3-D13**: the dance was chroma-keyed locally at 12 fps / 360×386 / 240 WebP
  frames (4,367,620 B), not left as NEEDS-FILE.
- **A3-D15**: Fool Night has no `streamingEpisodes`, so episode rows use the
  derived numbering path and are labelled `derived`.
- **A3-D18/A3-D19**: the extra 3.5 % lift stacks on CR-31; at 390 × 844 the name
  touches the final ~2 % of the banner fade (solid background), never the
  picture. The banner itself is unchanged.
- **Cast `full` fix** and **Home → S29 fix** were found by device proof and are
  committed separately (`b51c09d`, `482d27f`).
- **Full-screen rotation, trailer audio, airplane mode and the system file
  picker** are MANUAL under the ADB whitelist; tests cover the code paths.

## Final dock

Home · My List · Tokens · Profile, plus the round profile switcher. The Sources
tab stays removed.

## Counts

- **DONE:** 125.
- **TESTED:** 7.
- **PARTIAL:** 1 (physical three-size overlap; no other product gap).
- **UNVERIFIED-ON-DEVICE:** 0 code items; MANUAL checks listed below.
- **NEEDS-FILE:** 0.
- **BLOCKED:** 0.
- **N/A:** 1 (`MY_FIXES.md` absent).

## What I must provide or decide

1. **Batch B accounts/backend**: real comment threads and token balances need a
   backend, moderation and account model. The app currently ships the designed
   release empty state and read-only token copy.
2. **Movies and Series metadata provider**: AniList has none. The local sample
   catalogue stays until you choose a provider (it will need its own key and
   terms).
3. **AniList terms**: verify the current API terms before distributing or
   monetising. The client is deliberately conservative (30 req/min, no bulk
   catalogue download, no login).
4. **YouTube embed privacy**: the embed uses `youtube-nocookie.com`, but YouTube
   can still receive device/network data. A privacy-notice/consent decision is
   needed before release.
5. **Dance source quality**: the supplied MP4 keyed cleanly enough to ship. If
   you want a cleaner matte, supply an animated WebP/APNG/WebM with alpha at
   ≥ 360×386; the current 4.37 MB cut can be replaced without code changes.
6. **Companion payload**: confirm 53.5 MB is acceptable, or approve the
   reduction proposal above.
7. **Physical size checks**: 1080×2256 and a true 360 dp phone were not
   available; the 390×844 widget assertions and the 411×860 dp device pass.
8. **Hitori package**: only one `hitori` package exists in the supplied set, so
   there is no duplicate to choose between.

## Screens without a dedicated visual reference

S29 title sections V2 (hero/trailer, Episodes, Cast, Relations, Details,
Comments), the CR-53 profile dance/share block, and the previously flagged S80,
S84 and S91 have no dedicated reference screenshot. They follow the shared
design blocks, theme tokens and motion rules rather than a pixel reference.

## Closing

Batch A3 is complete through STEP 4. Per the task, **Batch B is not started**.
