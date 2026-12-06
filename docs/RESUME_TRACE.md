# Resume trace — 6 December 2026

One row per resumed item. **PASS** = done with evidence; **PARTIAL** = done with a named
gap; **NEEDS-FILE** = waiting on an owner file; **MANUAL** = cannot run under the device
whitelist.

| Item | Status | Evidence | Next |
|---|---|---|---|
| TMDB loading fix code | PASS | `f8d61c1`; `lib/features/metadata/data/*`; `test/tmdb_fix_test.dart` 10 passed | none |
| TMDB loading fix tests | PASS | `build_logs\tmdb_fix_test_green4.txt`; full suite 486 passed | none |
| Analyze | PASS | `build_logs\resume_analyze.txt` — 0 issues | none |
| Device reproduction | PASS | SM-A217F, Android 12; `build_logs\tmdb_live_session2/3/4*.log` | none |
| Nine Home rails | PASS | final profile log: 9/9 `state=ok`, items 20–40 | none |
| Image success | PASS | 39/39 final; 170/170 full live session; 0 errors | none |
| TMDB chips | PASS | K-Dramas 35, Recently Released Movies 20, Top Rated 20, etc. | none |
| Scoped/universal search | PASS | `tmdb_19_search_salt.png`, `tmdb_20_search_all.png` | none |
| Genres and Filters V3 | PASS | `tmdb_24_genres.png`–`tmdb_27_genres_filtered.png` | none |
| See All paging/precache | PASS | `tmdb_28_action_seeall.png`, `tmdb_29_seeall_page2.png`; page-2 request + live retry | none |
| Movie details/trailer/footer | PASS | `tmdb_13_movie_details.png`–`tmdb_16_movie_details_tab.png` | none |
| Series details/seasons | PASS | `tmdb_22_series_episodes.png`, `tmdb_23_series_season2.png` | none |
| Kids Mode gate | PASS | `tmdb_32_home_kids.png`; adult/Horror removed, restored | none |
| Cached-offline/stale cache | MANUAL | device whitelist forbids wireless/settings toggles; fake-HTTP tests cover | owner manual pass |
| Streaming provider shelves | PASS | `tmdb_10_crunchyroll.png` (40 anime), `tmdb_11_netflix.png` (40 TMDB) | none |
| Home hero taller/zoomed out | PASS | `tmdb_02_home_top.png`, `tmdb_33_profile_final_top.png` | none |
| Profile APK rebuild | PASS | 188,286,461 B; SHA-256 `1A86D78A…B644EF` | none |
| Release APKs rebuild | PASS | arm64 94,642,285 B; v7a 92,284,289 B; x86_64 96,100,105 B | none |
| A6-L01 rails/chips | PASS | live logs + rail table | none |
| A6-L02 search | PASS | `salt` scoped/universal | none |
| A6-L03 genres/filters | PASS | remote sheet, Apply/chips/Reset | none |
| A6-L04 See All paging | PASS | page-2 request at ~70% | none |
| A6-L05 movie details | PASS | muted trailer, cast, local file, footer | none |
| A6-L06 series details | PASS | season selector, 24 episodes loaded | none |
| A6-L07 Kids/offline | PARTIAL | Kids PASS; cached-offline MANUAL | owner manual pass |
| A6-L08 token builds/logs | PASS | profile + release with token; no bearer/token text in MOVEXA logs | none |
| A6 logo | NEEDS-FILE | only SVG in `D:\MOVEXA\user_assets\tmdb_logo` | owner supplies PNG |
| A6 release install/verify | PASS | `tmdb_37_release_home.png`, `tmdb_38_release_settings.png`; no SAMPLE pill | none |
| A6 cleanup | PASS | `/sdcard/a6_*.png` removed; 17 captures pulled to `visual_ref\verify\a6` | none |
| A5 release install | PASS | arm64 release installed with `-r`; versionCode 2001 | none |
| A5 Settings capture | PASS | `tmdb_38_release_settings.png`; no Tokens & Premium row | none |
| A5 reduce motion/Performance | PARTIAL | Settings/Appearance reached; long-list touch input unstable; widget/unit coverage passes | owner manual pass |
| A5 cleanup | PASS | `/sdcard/MOVEXA_TEST/` removed; 20 a5 captures pulled | none |
| Final docs | PASS | this file, `TMDB_FIX_STATE.md`, `TMDB_FIX_REPORT.md`, A6/A5 state and device docs | none |
| Final commit | PASS | `fix: TMDB loading` | none |
| Batch B | NOT STARTED | stop rule respected | wait for owner |

## Counts

- **TMDB fix:** 6/6 PASS (code, tests, analyze, device, builds, docs).
- **A6 live checks:** 7 PASS / 1 PARTIAL (L07 cached-offline MANUAL); logo NEEDS-FILE.
- **A6 device checks overall:** 30 PASS / 2 PARTIAL (T15 logo NEEDS-FILE, L07 cached-offline MANUAL).
- **A5 device checks:** 15 PASS / 1 PARTIAL / 0 BLOCKED.
- **APKs:** profile + 3 split release, all hashed above and in `TMDB_FIX_STATE.md`.
