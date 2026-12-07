# TMDB loading fix — state

**Updated:** 6 December 2026
**Task:** finish the TMDB loading fix, re-verify the Home hero/provider shelves and close the A6 live TMDB and A5 device leftovers.
**Position:** code and tests are committed; the live device pass is complete; final docs and the `fix: TMDB loading` commit are the last step. **Batch B is not started.**
**Follow-up:** AniList is now wired for Anime, Manga and Novels; see
`docs/ANILIST_CONNECT_STATE.md`.

## Result

The Home rails now load from TMDB on a token-backed build, including the rails that
previously stayed empty. On the final profile build all nine rails reported `state=ok`
with TMDB items, and every image request in the live runs succeeded.

| Rail | Endpoint / proxy | Final state | Items | Evidence |
|---|---|---|---:|---|
| Now Playing | `trending/all/day` proxy | ok | 20 | `build_logs\tmdb_live_session4_final_profile.log` |
| Recently Released | `discover/movie` + `discover/tv` (45-day window) | ok | 40 | same |
| Airing Now | `movie/now_playing` + `tv/on_the_air` | ok | 40 | same |
| Trending Now | `trending/all/day` | ok | 20 | same |
| Trending Movies | `trending/movie/day` | ok | 20 | same |
| Trending TV Series | `trending/tv/day` | ok | 20 | same |
| Top Rated | `movie/top_rated` + `tv/top_rated` | ok | 40 | same |
| Upcoming | `movie/upcoming` + `discover/tv` | ok | 39 | same |
| Recommended For You | library genres → `discover/movie` + `discover/tv`, else `trending/all/week` | ok | 40 | same |

**Images:** 39/39 success on the final profile pass; 170/170 success across the full live
session (chips, search, genres, See All, movie and series details). No image errors were
logged.

## What changed

- `TmdbClient` keeps a maximum of four parallel requests, retries 429/5xx/timeouts three
  times with jittered backoff, keeps stale cache entries when a refresh fails, and
  deduplicates in-flight requests.
- `TmdbProvider` reports a typed rail result and no longer drops a failed rail's cached
  items. Empty/failed rails keep a retry state instead of collapsing to a blank row.
- Home rails show poster skeletons while loading, a retry card on failure and an honest
  empty state. Chip changes and filter changes re-query through the same path.
- Streaming-provider pages use TMDB metadata with a brand profile: Crunchyroll is
  anime-only (`Animation` + Japanese), other services use their regional/genre identity,
  and a failed/empty match keeps the bundled local placeholders. Pages show a `TMDB`
  badge when live and a debug-only `SAMPLE` badge otherwise.
- Home hero is slightly zoomed out and taller: `heroHeightFraction` 0.58 → 0.70,
  `heroArtworkZoom` 1.12 → 1.0, `heroParallax` 24 → 0. The quick actions sit inside the
  hero above the Streaming services row. The same hero is used by anime, manga and novel
  Home. No Home button was removed or relabelled.
- `TmdbDiagnostics` logs only request shape, status, counts, timing, cache and image
  host/result. It is debug/profile-only and never logs the bearer token or headers.

## Verification

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | 0 issues | `build_logs\resume_analyze.txt` |
| `flutter test` | 486 passed | `build_logs\resume_tests_after_dock_fix.txt` |
| TMDB fix tests | 10 passed | `build_logs\tmdb_fix_test_green4.txt` |
| Live profile device pass | 9/9 rails ok, 100% images | `build_logs\tmdb_live_session2.log`, `tmdb_live_session3.log`, `tmdb_live_session4_final_profile.log` |
| Live chips | K-Dramas 35, Recently Released Movies 20, etc. | `build_logs\tmdb_live_session3.log` |
| Live search | `salt` → 13 scoped, 35 universal, all four types | `tmdb_19_search_salt.png`, `tmdb_20_search_all.png` |
| Live genres/filters | Original language, English + Spanish chips, Reset | `tmdb_24_genres.png`, `tmdb_25_genre_filters.png`, `tmdb_27_genres_filtered.png` |
| Live See All paging | Action 40, page 2 discover request at ~70% scroll | `tmdb_28_action_seeall.png`, `tmdb_29_seeall_page2.png` |
| Live movie details | Muted official trailer, TMDB footer, 24 cast, local-file entry | `tmdb_13_movie_details.png`–`tmdb_16_movie_details_tab.png` |
| Live series details | 7 seasons, 128 episodes, Season 2 loaded 24 episodes | `tmdb_22_series_episodes.png`, `tmdb_23_series_season2.png` |
| Live Kids Mode | adult/Horror titles removed, restored when off | `tmdb_32_home_kids.png` |
| Provider pages | Crunchyroll 40 anime titles, Netflix 40 TMDB titles | `tmdb_10_crunchyroll.png`, `tmdb_11_netflix.png` |
| Hero | taller, zoomed-out, reaches Schedule & lists/Genres | `tmdb_02_home_top.png`, `tmdb_33_profile_final_top.png` |
| Release | installed, no SAMPLE pill, no paid surface | `tmdb_37_release_home.png`, `tmdb_38_release_settings.png` |

A live retry was observed in the See All pass: `discover/movie` returned `status=0`,
retried once after 639 ms, then returned 200 with 20 items.

## A6 live checks

| ID | Status | Evidence |
|---|---|---|
| A6-L01 | PASS | nine rails and chips; Now Playing uses the documented `trending/all/day` proxy |
| A6-L02 | PASS | scoped and universal search with TMDB and the other types |
| A6-L03 | PASS | remote Genres, Original language row, Apply, chips, Reset |
| A6-L04 | PASS | Action See All page 2 request at ~70% scroll; images precached |
| A6-L05 | PASS | movie backdrop → muted trailer, audio off, full-screen control, local-file entry, cast/relations/details/footer |
| A6-L06 | PASS | series season selector, stills, episode number/name/date/runtime/overview |
| A6-L07 | PARTIAL | Kids Mode certification/Horror gate PASS; cached-offline is MANUAL because the device whitelist forbids wireless/settings toggles, and is covered by fake-HTTP tests |
| A6-L08 | PASS | token-backed profile and release; no bearer/authorization/token text in MOVEXA logs |

## Builds

| APK | Bytes | SHA-256 |
|---|---:|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | 188,286,461 | `1A86D78A404CDFCB0F9449783A4622164CC0A05F1B43E53BDB28AEE665B644EF` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | 94,642,285 | `56FA4ECAF305B2E543438153031ED486A226589066C3A6B1CE6CB650B29E56C9` |
| `build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` | 92,284,289 | `EE5695240970AB1C5E9C63B340A4FCD499983F75833F37C90119BC950AF751A6` |
| `build\app\outputs\flutter-apk\app-x86_64-release.apk` | 96,100,105 | `72C24C0D3C4C7AE52EDB86013448F28569FEA4790804B8D74F586A198672A572` |

The profile build was installed with `adb install -r -d`; the arm64 release with
`adb install -r`. Both use the existing debug certificate; no keystore or `C:\MOVEXA_KEYS`
content was touched.

## Open items

1. **TMDB logo:** still NEEDS-FILE. `D:\MOVEXA\user_assets\tmdb_logo\` contains only an
   SVG and the Flutter stack has no SVG renderer; no substitute was drawn.
2. **Cached-offline (A6-L07):** MANUAL on this device because the whitelist forbids
   wireless/phone-settings changes. The stale-while-revalidate and cached-offline paths
   remain covered by `test/tmdb_fix_test.dart`.
3. **A5 reduce motion / Performance mode:** not re-toggled on this device (touch input on
   the long Settings list was unstable); widget/unit coverage passes.
4. **Release signing / proxy:** the release is debug-signed. A public release still needs
   the owner-controlled signing configuration and the backend proxy.
5. **Minor UI overlap:** on the movie details page the inline full-screen trailer control
   shares a hit area with the app-bar Share button. The Trailer button path is unaffected;
   no button was removed or altered in this pass.

## Safety

- `env/dev.json` is present, ignored by `.gitignore:31`, and was never read, printed,
  copied or committed. Builds used only `--dart-define-from-file=env/dev.json`.
- No provider/extension/scraper/resolver/source catalogue was added. AniList was
  disabled during this pass; it is wired in the follow-up documented in
  `docs/ANILIST_CONNECT_STATE.md`. The network allowlist is unchanged. The app
  stays free.
- `/sdcard/a6_*.png` and `/sdcard/MOVEXA_TEST/` were deleted from the phone after the
  captures were pulled to `visual_ref\verify\` (not committed).
