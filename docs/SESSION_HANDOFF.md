# MOVEXA — session handoff

**Updated:** 6 December 2026
**Task:** Batch A6 brief (`D:\MOVEXA\prompts\BATCH_A6_ TMDB . md\batch a6.txt`) plus the
owner's decisions.
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A6 — CR-73–CR-76 (TMDB metadata and images for Movies & Series), STEP 0–3.
**Stop reason:** A6 code, specs, builds and docs are complete. **Batch B is not started.**
Live TMDB device checks and the token-backed release are NEEDS-FILE because `env/dev.json`
is absent.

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

The product remains fully free: no tokens, Premium, ads, payments or analytics. AniList
stays in the tree but is not wired. No provider, extension, repository, scraper, resolver,
content-detector, source catalogue, remote code or direct-play repository was added; the
only trailer is the official YouTube embed and the only local playback is the existing
user-picked file entry.

## Verification

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | **472 passed** (67 A6 tests) |
| Companion packages | **143 / 2,422 frames / 53,547,587 B / 0 mismatched** |
| Secrets | `env/dev.json` absent and ignored; no token text in sources; only examples tracked; `C:\MOVEXA_KEYS` untouched |
| Network | Two new HTTPS hosts only; cleartext disabled; AniList unconfigured |
| Watch providers | No TMDB watch-provider call; streaming stays SAMPLE |
| Ads/payments/analytics | None |
| Scraper/resolver/source system | None added |
| Profile APK | 188,286,461 B, SHA-256 `A19080F66EC2E4F81AD4E8799B8C9FAEFC5593B1CB0B0DB74A75143965759027` |
| Release splits | arm64 94,576,749 B `735D3C36A44F718BC3603A5A610E705F70988A2DE291A5055FB6A8BC5EA54E74`; v7a 92,267,905 B `BCDB95E75A4EAAFB9E20C101707AFB87FAF891742DE1FCDDAA1F6B7B48BE6230`; x86_64 96,100,105 B `82A1BBFABCCC632A4CE3E1CA3473B1B13DFF0026B752EB59A20C0E1472DDBBC4` |
| Device pass | 23 PASS / 1 PARTIAL (logo NEEDS-FILE) / 8 NEEDS-FILE (live TMDB); see `docs\BATCH_A6_DEVICE_CHECKS.md` |
| Release signing | Android Debug certificate `e739ad1a...fe86eb`; no keystore or `key.properties` |

Performance on the profile build: Home steady 0.0–8.7 % janky (total p90 14.81–16.23 ms;
cold 24.7 % / p90 24.47 ms), See All 6.9 % / p90 14.72 ms, title page 13.0 % / p90
24.17 ms. PSS: Home 166,509 KB, title details 166,767 KB. Evidence in `build_logs\a6_*`.

## NEEDS-FILE / owner inputs

1. **TMDB token.** Put the real v4 read token at `env/dev.json` and rebuild with
   `--dart-define-from-file=env/dev.json`. Never open, print, copy or commit
   `env/dev . json.txt`; it is the only non-example file currently under `env/` and does
   not match the expected name.
2. **TMDB logo.** The supplied file is SVG and the stack has no SVG renderer. The exact
   notice ships; the approved logo is NEEDS-FILE. Supply a PNG from the owner's files or
   approve an SVG renderer.
3. **Now Playing.** Confirm `trending/all/day` as the proxy or supply a live usage source.
4. **Streaming providers.** Confirm SAMPLE stays, or license a provider feed with the
   required JustWatch attribution.
5. **Public release.** A client-embedded token is extractable. Add the backend proxy in
   `SECURITY_NOTES.md` and an owner-controlled signing configuration (A6-D23).

## Device state

- **Samsung SM-A217F `RZ8N824RNGF`**, Android 12, 720 × 1600, 280 dpi. It was connected
  for the profile and release pass and disconnected at close-out.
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

**If the token arrives:** place it at `env/dev.json`, then build a profile/release with
`--dart-define-from-file=env/dev.json`, install with `adb install -r -d` if needed, and run
A6-L01–A6-L08 in `docs/BATCH_A6_DEVICE_CHECKS.md`: Home rails/chips, scoped/universal
search, Genres/Filters V3 remote sheet, See All paging/prefetch, movie details/trailer,
series seasons/episodes, Kids Mode + cached offline, and the token-backed release. Do not
print or commit the token; the release still needs the proxy for distribution.

**If Batch B is requested:** read `docs\BATCH_B_NOTES.md` and the owner's Batch B brief.
Batch B has not been started and nothing from it is in this tree.

**Routine checks:**

```powershell
flutter analyze
flutter test
python tools\generate_companion_assets.py --check
```

## Key facts and gotchas

- `env/dev.json` is ignored; the only real-looking secret file is `env/dev . json.txt`
  (262 B) and must never be opened.
- `MetadataService` is unconfigured without a token; all Movies & Series surfaces fall
  back to SAMPLE. The debug-only pill is `SAMPLE catalogue`.
- The A6 data layer uses `dart:io HttpClient` through `metadata_transport.dart`; there is
  no `http`/`dio` dependency. The allowlist is the only network boundary.
- `TmdbClient` reads `_language`/`_region` per request and includes them in cache keys;
  `MetadataService.updateMetadataLocale` applies Settings changes live.
- `RailFilterStore` is static; reset it in tests or chip selections leak between tests.
- Kids Mode allows G, PG, TV-Y, TV-Y7, TV-G, TV-PG and equivalents; unknown certification
  is hidden; Horror and the adult flag are excluded.
- The TMDB logo is not in the APK; the exact notice is. Do not draw a substitute.
- The release APKs are debug-signed verification builds, not distribution artifacts.
- `BUILD_INFO` still shows the static Phase 4.1 stamp `2026-11-29 13:24 | ef32c3e`; it is
  not the A6 commit hash.
- No Batch B work is present. Do not start it without the owner.
