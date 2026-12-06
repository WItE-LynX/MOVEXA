# Batch A6 — report

**Date:** 6 December 2026
**Product:** MOVEXA `com.lynxd.movexa`, Flutter/Android.
**Scope:** CR-73–CR-76 — TMDB metadata and images for Movies & Series only.
**Stop point:** A6 close-out. Batch B is not started.

## 1. Outcome

Movies & Series can use TMDB for titles, artwork and details through one allowlisted
HTTPS layer. TMDB is a metadata/image provider only: it supplies no streams, provider
lists, source catalogues, scrapers, resolvers or direct-play content. The official
YouTube embed remains the only trailer path.

The product stays fully free. There are no tokens, Premium tiers, ads, payments,
analytics or user accounts, and the 143 companion packages are byte-identical. The app
adds exactly two hosts — `api.themoviedb.org` and `image.tmdb.org` — and keeps AniList in
the tree but unconfigured.

`env/dev.json` was not available, so this run could not make a live TMDB request. The
compile-time token is empty, `TmdbProvider` is not configured, and every Movies & Series
surface falls back to the existing SAMPLE catalogue exactly as in A5. Live device checks
and the token-backed release are NEEDS-FILE, not silently claimed.

## 2. What changed

| Area | Change |
|---|---|
| CR-73 data layer | Typed `TmdbConfig`, models, client, mapping and provider; Bearer auth; `include_adult=false`; language/region; 20 req/s bucket; 429 `Retry-After` + backoff; in-flight dedupe; `append_to_response`; 12 h/24 h caches; stale-while-revalidate; 64 MB cap; 30-day purge; token redaction |
| CR-74 rails/search/genres/filters | Nine CR-57 rails and chips in order, each backed by a real query; `search/multi` with 2-character minimum and 400 ms debounce; universal merge by type; TMDB genre union; Filters V3 remote rows; Kids Mode gate; ~70 % paging and upcoming image precache; SAMPLE fallback and debug-only pill |
| CR-75 details/seasons/trailer | TMDB backdrop hero, 5 s then muted official trailer, audio off, full-screen, autoplay policies and pause rules; real season selector and episode rows; one local-file entry; cast with characters; collection/recommendations/similar; details with missing fields hidden; `Metadata provided by TMDB` footer |
| CR-76 attribution/settings | Exact TMDb notice on About, Contributors and Privacy Centre; TMDB metadata/artwork rows; open-source licences; Online metadata, Load images, Metadata language/region, Clear metadata cache with size and Autoplay trailers; all persist |
| Docs | `BATCH_A6_STATE/PLAN/DECISIONS/TRACE/REPORT/DEVICE_CHECKS`, `TMDB_MAPPING`, `SETTINGS_AUDIT`, `SECURITY_NOTES`, `SESSION_HANDOFF` |
| Specs | CR-73–CR-76, D-TOK-73–D-TOK-82, `14_NETWORK_AND_METADATA.md`, README register |

## 3. Verification

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | **472 passed** (67 A6 tests: 21 M1, 23 M2, 12 M3, 11 M4) |
| Companion packages | **143 / 2,422 frames / 53,547,587 B / 0 mismatched** |
| Secrets / keystores | `env/dev.json` absent and ignored; no token text in sources; only placeholder/example files tracked; `C:\MOVEXA_KEYS` untouched |
| Network allowlist | Exactly two new HTTPS hosts; cleartext disabled; AniList still unconfigured |
| Watch providers | No TMDB watch-provider call; streaming row and provider pages stay SAMPLE |
| Ads / payments / analytics | No SDK or dependency |
| Scraper / resolver / source system | None added; Sources remains the A5 shell |
| A6 raw hex / font sizes | None added outside the theme |
| APKs | Profile + three split release APKs built and hashed below |
| Device pass | 23 PASS, 1 PARTIAL (logo NEEDS-FILE), 8 NEEDS-FILE (live TMDB); no crash/ANR |
| Performance | Home steady 0.0–8.7 % janky (p90 14.81–16.23 ms); See All 6.9 % (p90 14.72 ms); title page 13.0 % (p90 24.17 ms); PSS 166,509–166,767 KB |
| Release signing | Debug certificate; no keystore or `key.properties`; verification build only |

## 4. NEEDS-FILE and owner inputs

1. **`env/dev.json` / live token.** Needed for live rails, search, genres, filters,
   details, seasons, Kids Mode, cached offline and the token-backed release. The only
   file currently under `env/` has a nonstandard name and was never opened; the token
   must be placed at `env/dev.json` and injected with
   `--dart-define-from-file=env/dev.json`.
2. **TMDB logo.** The owner supplied one SVG and the stack has no SVG renderer. The exact
   notice ships; the approved logo remains NEEDS-FILE. A PNG from the owner's files or an
   approved SVG renderer closes it. No logo was drawn or recoloured.
3. **Now Playing proxy.** `trending/all/day` is documented as a proxy for live usage.
   Confirm it or supply a real usage source.
4. **Streaming provider data.** SAMPLE stays unless the owner licenses a provider feed
   with the required JustWatch attribution; no watch-provider endpoint is called.
5. **Backend proxy.** A token in a release APK is extractable. A public release needs the
   proxy in `SECURITY_NOTES.md` and an owner-controlled signing configuration.

## 5. Builds and device evidence

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 188,286,461 | `A19080F66EC2E4F81AD4E8799B8C9FAEFC5593B1CB0B0DB74A75143965759027` |
| `app-arm64-v8a-release.apk` | 94,576,749 | `735D3C36A44F718BC3603A5A610E705F70988A2DE291A5055FB6A8BC5EA54E74` |
| `app-armeabi-v7a-release.apk` | 92,267,905 | `BCDB95E75A4EAAFB9E20C101707AFB87FAF891742DE1FCDDAA1F6B7B48BE6230` |
| `app-x86_64-release.apk` | 96,100,105 | `82A1BBFABCCC632A4CE3E1CA3473B1B13DFF0026B752EB59A20C0E1472DDBBC4` |

The profile APK was installed with `adb install -r -d` because the phone held versionCode
2001 and the profile is versionCode 1. The arm64 release (versionCode 2001) was installed
with `-r` over it. The SAMPLE pass covered Home, nine rails, search, Genres, Filters V3
rows, See All, title tabs, trailer fallback, Privacy Centre, language/region/autoplay
persistence, About/Contributors, debug pill, offline launch, performance/PSS and the
release surfaces. The one PARTIAL is the missing logo. The 8 NEEDS-FILE checks are live
TMDB paths; they are listed in `docs\BATCH_A6_DEVICE_CHECKS.md`.

At close-out the app data was cleared and defaults were observed again: Online metadata
On, Metadata language English, Metadata region United Kingdom (the device region), Load
images Always, Autoplay trailers Always, no saved metadata. The phone disconnected before
the on-device captures could be deleted; `/sdcard/a6_*.png` may remain.

## 6. Boundaries preserved

- No visible provider, extension, repository, scraper, resolver, content-detector, source
  catalogue, remote code or direct-play repository.
- No TMDB watch-provider, person, account or analytics endpoint.
- No account, profile, library or history data is sent; requests carry only
  language/region, genre/list filters and the query.
- No bulk download; pages are lazy and cached.
- No token, Premium, ads or payment surface; no keystore or `key.properties`.
- “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” remain official provider
  names in SAMPLE streaming data; “JustWatch TV+” is also pre-existing SAMPLE data, not
  TMDB watch-provider data.
- Batch B is not started.
