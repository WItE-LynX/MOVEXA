# MOVEXA — session handoff

> **Latest backup:** `docs/SESSION_BACKUP_SOURCE_STREAMING.md` (updated 11 December 2026).
> Read that first for the current Mihon/source state and next steps. This file
> keeps the wider project history.

**Updated:** 7 December 2026; current state 11 December 2026.
**Task:** Batch A6 brief (`D:\MOVEXA\prompts\BATCH_A6_ TMDB . md\batch a6.txt`)
plus the owner's decisions, then the AniList connect follow-up.
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A6 — CR-73–CR-76 (TMDB metadata and images for Movies & Series),
STEP 0–3, plus the follow-up that wires AniList for Anime/Manga/Novels.
**Stop reason:** A6 code, specs, builds and docs are complete; AniList is wired
and live-checked against the API. **Batch B is not started.**
The TMDB live device pass is complete; the AniList device pass is pending
because the phone is disconnected. The public release still needs the owner's
signing configuration and backend proxy.

> **Current state (11 Dec 2026):** content language is badge-only — it never
> translates, renames or suffixes metadata titles. HINDI/DUB/SUB badges come
> from metadata dubs or real installed-source observations via
> `SourceLanguageDetector`; metadata language defaults to English independently.
> Commit `14bc4dc`, full suite 619, profile APK installed and device-verified.
> The app still hosts CloudStream `.cs3` and Mihon/Keiyoushi APK extensions;
> Mihon search/details/chapters and real source reading remain device-verified
> from the 10 Dec baseline: commit `7c7669e`, full suite 575. Both commits are
> local only.
> See `docs/SESSION_BACKUP_SOURCE_STREAMING.md` for the latest sections.

## Position

| Step | Status |
|---|---|
| STEP 0 baseline, backup, tag | DONE — `c41f541`, tag `batch-a6-start`; backup SHA-256 `9E72DBF1A54895DA2E28BDDCDEC3BD3FD921933FEDA4F47F078D73C6223AAC62` |
| STEP 1 specs and docs | DONE — SPEC `fb076fe`; app docs `5339dd4` |
| M1 CR-73 data layer | DONE — `65abcf2` |
| M2 CR-74 rails/search/genres/filters | DONE — `bf71a32` |
| M3 CR-75 details/seasons/trailer | DONE — `22d18f7` |
| M4 CR-76 attribution/settings | DONE — `632d067` |
| STEP 3 device/perf/release/docs | DONE — SAMPLE pass 23 PASS / 1 PARTIAL / 8 NEEDS-FILE; profile + split release APKs; trace/report/device checks written; close-out commit |
| AniList connect follow-up | CODE/TESTS DONE — dual-provider routing, live API checks, restored Home chips, profile APK installed; Anime/Manga chip device checks pass. Novel chip check, Kids Mode and phone cleanup remain pending. |
| Source settings follow-up | CODE/TESTS DONE - S15/S17-S22/S25/S27/S28 plus the S16 shortcut; real CloudStream/generic repository metadata fetch added after device feedback, 10 source tests. Device verification in progress. See `docs/SOURCE_SETTINGS_STATE.md`. |
| Mihon manga host and reader | DONE — commit `7c7669e`; device-verified MangaDex search → details → 29-page chapter; full suite 575 passed. See `docs/SESSION_BACKUP_SOURCE_STREAMING.md` §10. |
| Batch B | **NOT STARTED** |

## What is in the build

TMDB can supply Movies & Series metadata and images when a compile-time read token is
present. One allowlisted HTTPS layer talks to `api.themoviedb.org` (metadata) and
`image.tmdb.org` (images) only. The nine CR-57 rails and chips map to real TMDB queries;
search is scoped/universal with a 2-character minimum and 400 ms debounce; Genres and
Filters V3 use TMDB data; Kids Mode is conservative; details use TMDB backdrops, official
embedded trailers, real seasons/episodes, cast, relations and a
`Metadata provided by TMDB` footer. About/Contributors show the exact TMDb notice, and
Privacy Centre controls Online metadata, image loading, metadata language/region, cache
clearing and autoplay. The exact notice is:

> This product uses the TMDb API but is not endorsed or certified by TMDb.

Without a token the app uses the existing SAMPLE catalogue exactly as in A5. The debug
build shows a `SAMPLE catalogue` pill; profile/release do not.

AniList is now wired for Anime, Manga and Novels and needs no token. `MetadataService`
holds TMDB as `provider` and AniList as `animeProvider`; `_providerFor(type)` sends
`movieTv` to TMDB and the other three types to AniList. Home, scoped/universal search,
Genres, genre See All paging and details all use the matching provider. Home rail chips
are visible again for every section and each chip is a live provider query: AniList kind,
decade, format, status, genre/tag/demographic and episode/chapter chips map to real
GraphQL arguments instead of filtering the first page on the device. Novel queries
ask for `format: NOVEL`; manga queries exclude `NOVEL`; AniList cache keys are namespaced
`anilist:`. The live API pass returned 9 rails × 24 items for each type, 20/20/13 search
hits, 19 genres, 24 novel browse results and Cowboy Bebop details with 5 relations and
12 cast. See `docs/ANILIST_CONNECT_STATE.md`.

**7 Dec baseline (historical):** the product remains fully free: no tokens,
Premium, ads, payments or analytics. At that checkpoint no provider, extension,
repository, scraper, resolver, content-detector, source catalogue, remote code or
direct-play repository was present; the only trailer was the official YouTube
embed and the only local playback was the existing user-picked file entry.

**10 Dec update:** CloudStream `.cs3` and Mihon/Keiyoushi extension hosts now
provide real source search, details, chapters and direct playback/reader pages.
See `docs/SESSION_BACKUP_SOURCE_STREAMING.md` §10.

**7 Dec baseline (historical):** the source-management UI was local: Settings →
Sources opens S25, the Sources tab has the same gear shortcut, and
S15/S17–S22/S25/S27/S28 render the reference hierarchy with MOVEXA tokens. Only
the built-in TMDB and AniList metadata providers are pre-installed; every
external ecosystem starts empty. Adding a repo/addon saved a local URL and three
deterministic preview sources; nothing was fetched, parsed or executed, and
source health was simulated. See `docs/SOURCE_SETTINGS_STATE.md`.

**10 Dec update:** repositories and plugin lists are fetched, Mihon APKs and
CloudStream `.cs3` files are downloaded/executed, and Mihon manga pages render;
source health remains a local simulation.

## Verification (7 Dec baseline)

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | **507 passed** (11 AniList routing/query/chip tests + 10 source tests) |
| Companion packages | **143 / 2,422 frames / 53,547,587 B / 0 mismatched** |
| Secrets | `env/dev.json` present and ignored; never opened, printed or copied; `C:\MOVEXA_KEYS` untouched |
| Network | TMDB + AniList HTTPS hosts only; cleartext disabled; AniList needs no token |
| AniList live API | Home 9×24 per type, search 20/20/13, 19 genres, 24 novel browse, details ok |
| Watch providers | No TMDB watch-provider call; streaming stays SAMPLE |
| Ads/payments/analytics | None |
| Scraper/resolver/source system | Metadata manifest reader only; no extension binaries or playback resolver |
| Profile APK | rebuilding after the metadata-fetch change; hash recorded in `docs/SOURCE_SETTINGS_STATE.md` |
| Release splits | arm64 94,707,873 B `EAC1EA1020401DE19A07B86DF4467D8425737E80D15B5E9C5AE8DE4C6D8ECEDE`; v7a 92,382,645 B `6280B30373EE53A3F6D19F567FB2F9CA2C55F85E6F335C23D3D94A3EDAC01407`; x86_64 96,231,229 B `CAEAE694DBA6B61880D694CD3B641A7E2C41B7ECF82EBEE0306E215119B64B18` |
| Device pass | 23 PASS / 1 PARTIAL (logo NEEDS-FILE) / 8 NEEDS-FILE (live TMDB); see `docs\BATCH_A6_DEVICE_CHECKS.md` |
| Release signing | Android Debug certificate `e739ad1a...fe86eb`; no keystore or `key.properties` |

Performance on the profile build: Home steady 0.0–8.7 % janky (total p90 14.81–16.23 ms;
cold 24.7 % / p90 24.47 ms), See All 6.9 % / p90 14.72 ms, title page 13.0 % / p90
24.17 ms. PSS: Home 166,509 KB, title details 166,767 KB. Evidence in `build_logs\a6_*`.

## NEEDS-FILE / owner inputs

1. **TMDB token.** `env/dev.json` is present and ignored by `.gitignore:31`. It was
   never opened, printed, copied or committed; builds use only
   `--dart-define-from-file=env/dev.json`. Never open the token file.
2. **AniList and source-settings device pass.** The API is live-checked from the dev
   machine, but the phone `RZ8N824RNGF` was disconnected, so Anime/Manga/Novel Home,
   search, genres, See All and details have not been captured on device. Run the
   checklist in `docs/ANILIST_CONNECT_STATE.md` when it reconnects, then the source
   checks in `docs/SOURCE_SETTINGS_STATE.md`.
3. **TMDB logo.** The supplied file is SVG and the stack has no SVG renderer. The exact
   notice ships; the approved logo is NEEDS-FILE. Supply a PNG from the owner's files or
   approve an SVG renderer.
4. **Now Playing.** Confirm `trending/all/day` as the proxy or supply a live usage source.
5. **Streaming providers.** Confirm SAMPLE stays, or license a provider feed with the
   required JustWatch attribution.
6. **Public release.** A client-embedded token is extractable. Add the backend proxy in
   `SECURITY_NOTES.md` and an owner-controlled signing configuration (A6-D23).

## Device state

- **Samsung SM-A217F `RZ8N824RNGF`**, Android 12, 720 × 1600, 280 dpi. It was connected
  for the A6 profile/release pass, then disconnected. It stayed disconnected for the
  AniList follow-up and the source-settings follow-up (`adb devices` empty), so the new
  APKs are built but not installed.
- The arm64 **release** APK is installed last. App data was cleared with
  `adb shell pm clear com.lynxd.movexa`; defaults are Online metadata On, Metadata language
  English, Metadata region United Kingdom (GB — the device region), Load images Always,
  Autoplay trailers Always, no saved metadata, Kids Mode Off.
- Profile/debug APKs are versionCode 1; the release is versionCode 2001. They use the same
  debug certificate, so data survives a replace; use `adb install -r -d` when installing
  the lower-versionCode profile/debug build over the release.
- `/sdcard/a6_*.png` may remain because the phone disconnected before cleanup. Pulled
  captures are in `D:\MOVEXA\visual_ref\verify\a6\` (not committed).
- Late captures show a green screen-edge outline from a pre-existing phone accessibility
  overlay (`com.a0soft.gphone.acc.free`, `com.tafayor.hibernator`), not MOVEXA.

## How to resume

**If the token changes or a clean rebuild is needed:** build a profile/release with
`--dart-define-from-file=env/dev.json`, install with `adb install -r -d` if needed, and run
A6-L01–A6-L08 in `docs/BATCH_A6_DEVICE_CHECKS.md`: Home rails/chips, scoped/universal
search, Genres/Filters V3 remote sheet, See All paging/prefetch, movie details/trailer,
series seasons/episodes, Kids Mode + cached offline, and the token-backed release. Do not
print or commit the token; the release still needs the proxy for distribution. For
Anime/Manga/Novels run the AniList checklist in `docs/ANILIST_CONNECT_STATE.md`.
For the source screens run the checklist in `docs/SOURCE_SETTINGS_STATE.md`; capture
only under `/sdcard/MOVEXA_TEST/`, pull to `visual_ref/verify/`, then delete from the
phone. Do not read, print or commit `env/dev.json`.

**If Batch B is requested:** read `docs\BATCH_B_NOTES.md` and the owner's Batch B brief.
Batch B has not been started and nothing from it is in this tree.

**Routine checks:**

```powershell
flutter analyze
flutter test
python tools\generate_companion_assets.py --check
```

## Key facts and gotchas

- `env/dev.json` is present, ignored by `.gitignore:31` and must never be opened,
  printed or committed; builds use only `--dart-define-from-file=env/dev.json`.
- `MetadataService` holds TMDB as `provider` and AniList as `animeProvider`; without a
  TMDB token the Movies & Series surfaces fall back to SAMPLE while Anime/Manga/Novels
  stay live on AniList. The debug-only pill is `SAMPLE catalogue` per section.
- The A6 data layer uses `dart:io HttpClient` through `metadata_transport.dart`; there is
  no `http`/`dio` dependency. The allowlist is the only network boundary.
- `TmdbClient` reads `_language`/`_region` per request and includes them in cache keys;
  `MetadataService.updateMetadataLocale` applies Settings changes live.
- `RailFilterStore` is static; reset it in tests or chip selections leak between tests.
- Kids Mode allows G, PG, TV-Y, TV-Y7, TV-G, TV-PG and equivalents; unknown certification
  is hidden; Horror and the adult flag are excluded.
- The TMDB logo is not in the APK; the exact notice is. Do not draw a substitute.
- The release APKs are debug-signed verification builds, not distribution artifacts.
- Source screens keep every choice in `SharedPreferences` under `sources.*`; external
  ecosystems start empty and added repos generate local preview sources only.
- `BUILD_INFO` still shows the static Phase 4.1 stamp `2026-11-29 13:24 | ef32c3e`; it is
  not the A6 commit hash.
- No Batch B work is present. Do not start it without the owner.
