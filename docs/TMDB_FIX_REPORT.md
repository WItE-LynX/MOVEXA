# TMDB loading fix — report

**Date:** 6 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12, 720 × 1600 px, 280 dpi
**Builds:** profile and split release, both built with
`--dart-define-from-file=env/dev.json`
**Scope:** TMDB Home rails, live metadata/images, streaming-provider shelves, Home hero.
**Not in scope:** Batch B, providers/extensions, scrapers, resolvers, source catalogues,
AniList, paid features.

## Problem

On a token-backed build some TMDB Home rails could stay empty or fall back to the SAMPLE
catalogue. The failure was not one bad endpoint: a slow or failed request could block the
rest of the rail, a failed refresh discarded usable cached rows, and a rail had no retry
or skeleton state to tell an empty result from a loading one. Streaming-provider pages
also needed brand-aware TMDB results rather than a generic list.

## Fix

- Four parallel TMDB requests at most; three retries with jittered backoff for 429, 5xx
  and timeouts; in-flight dedupe.
- Stale-while-revalidate: keep the last good cache entry when a refresh fails, and keep
  the rail populated instead of blanking it.
- Typed rail results and UI states: skeleton while loading, retry card on failure, honest
  empty state, and a working retry action.
- Chip/filter changes go through the same retry and cache path.
- Provider pages use `provider_tmdb_profiles.dart`: Crunchyroll is anime-only; regional
  and genre identities are applied to the other services; an empty/failed TMDB match
  keeps the bundled local placeholders.
- Home hero is taller and slightly zoomed out (`0.70`, `1.0`, parallax `0`) and reaches
  the Schedule & lists / Genres row. The same hero is used for anime, manga and novel.
  No Home button was deleted or altered.
- `TmdbDiagnostics` logs request shape, status, counts, timing, cache and image result
  only. It never logs the token or request headers and is debug/profile-only.

## Verification

- `flutter analyze`: 0 issues.
- `flutter test`: 486 passed.
- Live profile device pass: all nine rails `state=ok`; 39/39 images on the final pass and
  170/170 across the full live session; no image errors.
- Live chips: K-Dramas 35, Recently Released Movies 20, Top Rated Movies/Series 20,
  Trending Movies Bollywood 20, Upcoming Dramas 20 (earlier pass), plus the final-build
  default chips.
- Live search: `salt` → 13 scoped TMDB titles and 35 universal titles across all four
  types.
- Live Genres: TMDB genre union, remote Filters V3 with Original language, English +
  Spanish applied as chips, Reset clears them.
- Live See All: Action 40 titles; a page-2 `discover/movie` request fired at ~70% scroll;
  a live `status=0` retry recovered after 639 ms.
- Live movie details: The Gallerist, muted official trailer, TMDB footer, 24 cast,
  `Play your own file`, details tab.
- Live series details: The Real Housewives of Salt Lake City, 7 seasons, 128 episodes,
  Season 2 loaded 24 episodes with stills, dates, runtimes and overviews.
- Kids Mode: adult/Horror titles removed from Home; restored when off.
- Provider pages: Crunchyroll 40 anime titles, Netflix 40 TMDB titles, both with the TMDB
  badge and no SAMPLE pill on the profile/release build.
- Release: installed over the profile build, no SAMPLE pill, no paid surface; Settings
  captured.
- Retry/cache/parallel-limit/empty/failed-rail/placeholder paths are covered by
  `test/tmdb_fix_test.dart`.

## Per-rail result (final profile pass)

| Rail | State | Items |
|---|---|---:|
| Now Playing | ok | 20 |
| Recently Released | ok | 40 |
| Airing Now | ok | 40 |
| Trending Now | ok | 20 |
| Trending Movies | ok | 20 |
| Trending TV Series | ok | 20 |
| Top Rated | ok | 40 |
| Upcoming | ok | 39 |
| Recommended For You | ok | 40 |

## APKs

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 188,286,461 | `1A86D78A404CDFCB0F9449783A4622164CC0A05F1B43E53BDB28AEE665B644EF` |
| `app-arm64-v8a-release.apk` | 94,642,285 | `56FA4ECAF305B2E543438153031ED486A226589066C3A6B1CE6CB650B29E56C9` |
| `app-armeabi-v7a-release.apk` | 92,284,289 | `EE5695240970AB1C5E9C63B340A4FCD499983F75833F37C90119BC950AF751A6` |
| `app-x86_64-release.apk` | 96,100,105 | `72C24C0D3C4C7AE52EDB86013448F28569FEA4790804B8D74F586A198672A572` |

## Open

- TMDB logo remains NEEDS-FILE (only an SVG is supplied; no SVG renderer).
- Cached-offline part of A6-L07 is MANUAL because the device whitelist forbids wireless
  changes; the fake-HTTP tests cover it.
- A5 reduce-motion / Performance-mode toggles were not re-verified on this device; the
  widget/unit coverage passes.
- Release is debug-signed; public release still needs the owner signing configuration and
  backend proxy.
- Minor UI overlap on movie details: the inline full-screen trailer control shares a hit
  area with the app-bar Share button. The Trailer button path is unaffected; no button
  was removed or altered.

## Safety

`env/dev.json` is ignored and was never read, printed, copied or committed. No token text
appears in MOVEXA logs or these docs. No provider/scraper/resolver/source system was
added. AniList stays disabled; the allowlist is unchanged; the app stays free. Batch B
was not started.
