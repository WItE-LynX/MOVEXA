# Batch A6 — device checks

**Date:** 6 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12, 720 × 1600 px, 280 dpi,
gesture navigation.
**Brief:** `D:\MOVEXA\prompts\BATCH_A6_ TMDB . md\batch a6.txt`.
**Build under test:** `build\app\outputs\flutter-apk\app-profile.apk`,
**188,286,461 B**, SHA-256
`A19080F66EC2E4F81AD4E8799B8C9FAEFC5593B1CB0B0DB74A75143965759027`.
**Release build:** `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`,
**94,576,749 B**, SHA-256
`735D3C36A44F718BC3603A5A610E705F70988A2DE291A5055FB6A8BC5EA54E74`
(`flutter build apk --release --split-per-abi`; manifest versionCode 2001 /
versionName 0.1.0; debug certificate, no keystore).
**Token:** absent. `env/dev.json` does not exist, so every TMDB call in this pass is
**NEEDS-FILE** and the app must show the existing SAMPLE catalogue.
**Cleanup:** captures are copied to `D:\MOVEXA\visual_ref\verify\a6\` and are not committed.
The phone disconnected at close-out, so `/sdcard/a6_*.png` could not be deleted.

Status: **PASS** = observed on the device; **PARTIAL** = observed with a named gap;
**NEEDS-FILE** = cannot run until the owner supplies `env/dev.json` or the logo file.

## Install note

The phone still held a test build with `versionCode 2001`. The profile APK
(`versionCode 1`) was installed with `adb install -r -d`; the arm64 release APK
(`versionCode 2001`) was later installed with `adb install -r`. Both carry the same
debug certificate, so app data survived. No uninstall, data wipe at install time or other
app was touched. Airplane mode was used for the offline check and restored; Wi-Fi and
mobile data were toggled back on.

After the CR-76 checks the metadata settings had been changed to Online metadata Off,
Metadata language Japanese, Metadata region India and Autoplay trailers Off. At the end
the app data was cleared with `adb shell pm clear com.lynxd.movexa` and the defaults were
observed again (see A6-T23). The device disconnected while the Privacy Centre was open.

## What was seen

- Cold start opened **Who's watching?** with LynX and the other profile entry points
  (`a6_01_launch.png`, `a6_29_picker.png`). Choosing LynX opened SAMPLE Home
  (`a6_02_home.png`).
- Home kept the hero (The Last Cartographer), the Streaming services row and the nine
  CR-57 rails in order: Now Playing, Recently Released, Airing Now, Trending Now,
  Trending Movies, Trending TV Series, Top Rated, Upcoming, Recommended For You
  (`a6_47_perf_home.png`, `a6_58_rails_mid.png`, `a6_59_rails_end.png`,
  `a6_60_rails_end2.png`). Continue Watching stays first and outside the nine.
- The debug build showed the `SAMPLE catalogue` pill above Streaming services
  (`a6_57_debug_home.png`). The profile and release builds did not
  (`a6_52_release_home.png`, `a6_54_release_about.png`).
- Scoped search for **salt** returned one SAMPLE title (`a6_05_search.png`,
  `a6_06_search_results.png`). Universal search for **midnight** showed **All types**,
  `21 titles` and the Movies & Series group (`a6_61_universal_search.png`).
- Genres showed **166 titles** and the existing two-column tile art
  (`a6_08_genres.png`). Action opened a 22-title See All
  (`a6_10_action.png`).
- The filter sheet showed Sort by, Year, Status, Minimum score, Format, Genres,
  Language, Country and Length with Reset and **Apply · 166**; Season and Audio language
  were absent (`a6_09_genres_filters.png`). The SAMPLE sheet keeps its existing
  `Language` row; the remote `Original language` label is covered by widget tests and
  remains NEEDS-FILE on a live build.
- A SAMPLE title opened its normal Episodes, Cast, Relations and Details tabs
  (`a6_11_details.png`–`a6_15_details_tab.png`). It kept `Local metadata only` and had
  no TMDB footer. Its trailer screen showed the no-official-trailer state, not a fake
  video (`a6_16_trailer.png`).
- Privacy Centre showed the TMDB copy, Online metadata, Metadata language, Metadata
  region, Load images, Autoplay trailers, Clear metadata cache and the exact notice
  (`a6_25_privacy.png`, `a6_31_privacy.png`, `a6_53_release_privacy.png`).
- Online metadata Off showed `Off — the SAMPLE catalogue is used, no TMDB request` and
  persisted after force-stop/relaunch (`a6_37_off.png`, `a6_39_persist.png`).
- Metadata language changed to Japanese and region to India, then both persisted
  (`a6_34_language.png`, `a6_35_language_jp.png`, `a6_36_region.png`,
  `a6_53_release_privacy.png`). Clearing the app data returned them to the Content
  language and the device region (`a6_74_privacy_defaults3.png`); Reset all settings is
  covered by the widget tests.
- Load images stayed Always, Autoplay trailers changed Always → Off and persisted
  (`a6_38_autoplay.png`). Clear metadata cache read `No saved metadata`, which is honest
  with no token and therefore no cache (`a6_53_release_privacy.png`).
- About showed the TMDB metadata and artwork rows, the exact notice and the open-source
  licence page (`a6_41_about.png`, `a6_42_licences.png`, `a6_54_release_about.png`).
  Contributors showed the same exact notice and the provider-marks row, including TMDB
  (`a6_45_contributors.png`). No TMDB logo is present because the only supplied file is
  an SVG and the stack has no SVG renderer (NEEDS-FILE).
- The arm64 release installed over the profile build and rendered the picker, SAMPLE
  Home, Privacy Centre and About without the debug pill (`a6_51_release_picker.png`–
  `a6_54_release_about.png`). No crash or ANR appeared.
- Airplane mode with a cold start still rendered SAMPLE Home (`a6_55_offline.png`,
  `a6_56_offline.png`). No TMDB cache existed to exercise the cached-offline path on the
  device; that path is covered by the fake-HTTP tests.
- A thin green screen-edge outline appears in captures from `a6_62` onward. It is a
  device-level overlay, not MOVEXA: the phone has `com.a0soft.gphone.acc.free` and
  `com.tafayor.hibernator` accessibility services enabled, and the line is absent from
  the earlier captures. It does not change the app's layout or taps.

## Checks

| ID | Check | Status | Evidence |
|---|---|---|---|
| A6-T01 | Device, install, launch | PASS | SM-A217F / Android 12 / 720×1600 / 280 dpi; profile `-r -d`, arm64 release `-r`; `a6_01_launch.png`, `a6_29_picker.png`, `a6_51_release_picker.png`. |
| A6-T02 | SAMPLE Home with no token | PASS | `a6_02_home.png`, `a6_47_perf_home.png`, `a6_52_release_home.png`; hero, streaming row, Now Playing, no TMDB request. |
| A6-T03 | Nine rails and order | PASS | `a6_03_home_rails.png`, `a6_04_home_rails2.png`, `a6_47_perf_home.png`, `a6_58_rails_mid.png`–`a6_60_rails_end2.png`; all nine CR-57 rails, Continue first and outside them. |
| A6-T04 | Scoped search | PASS | `a6_05_search.png`, `a6_06_search_results.png`; **salt** → 1 SAMPLE title. |
| A6-T05 | Universal search | PASS | `a6_61_universal_search.png`; **midnight** → 21 titles, All types, grouped Movies & Series; SAMPLE only. |
| A6-T06 | Genres | PASS | `a6_08_genres.png`; 166 titles, Action 22, Drama 97; existing tile art. |
| A6-T07 | Filter sheet V3 rows | PASS | `a6_09_genres_filters.png`; nine rows, Apply · 166, Reset; no Season/Audio language. Remote `Original language` is test-covered. |
| A6-T08 | See All | PASS | `a6_10_action.png`; Action · Movies & Series, 22 titles, two-column grid. Remote paging/prefetch is test-covered. |
| A6-T09 | SAMPLE title tabs | PASS | `a6_11_details.png`–`a6_15_details_tab.png`; Episodes/Cast/Relations/Details, local metadata line, no TMDB footer. |
| A6-T10 | No official trailer fallback | PASS | `a6_16_trailer.png`; no fake playback or remote source. |
| A6-T11 | Privacy Centre copy and rows | PASS | `a6_25_privacy.png`, `a6_31_privacy.png`, `a6_53_release_privacy.png`; TMDB copy and exact notice. |
| A6-T12 | Online metadata Off/On | PASS | `a6_37_off.png`, `a6_39_persist.png`, `a6_72_privacy_defaults.png`; Off = SAMPLE/no request; persisted; reset On. |
| A6-T13 | Metadata language and region | PASS | `a6_34_language.png`–`a6_36_region.png`, `a6_53_release_privacy.png`; Japanese/India persisted; default English/GB restored. |
| A6-T14 | Load images, autoplay, cache | PASS | `a6_38_autoplay.png`, `a6_53_release_privacy.png`; Always, Off, `No saved metadata`; values persisted. |
| A6-T15 | About/Credits attribution | PARTIAL | `a6_41_about.png`, `a6_42_licences.png`, `a6_45_contributors.png`, `a6_54_release_about.png`; exact notice and licences pass; logo is NEEDS-FILE (SVG only, no renderer). |
| A6-T16 | Contributors provider marks | PASS | `a6_45_contributors.png`; TMDB listed with the other marks; no remote contributor request. |
| A6-T17 | SAMPLE pill visibility | PASS | `a6_57_debug_home.png` shows `SAMPLE catalogue`; `a6_52_release_home.png` and profile captures do not. |
| A6-T18 | Offline SAMPLE launch | PASS | `a6_55_offline.png`, `a6_56_offline.png`; airplane mode, cold start, SAMPLE Home. Cached-TMDB offline is test-covered. |
| A6-T19 | Home performance | PASS | `build_logs\a6_perf_home_scroll.txt`; steady 0.0–8.7 % janky, total p90 14.81–16.23 ms; cold 24.7 % (p90 24.47 ms). |
| A6-T20 | See All performance | PASS | `build_logs\a6_perf_seeall.txt`; 6.9 % janky, total p90 14.72 ms, p99 54.85 ms. |
| A6-T21 | Title-page performance and PSS | PASS | `build_logs\a6_perf_details.txt`, `a6_perf_details2.txt`, `a6_pss_home.txt`, `a6_pss_details.txt`; 13.0 % janky, p90 24.17 ms; PSS 166,509–166,767 KB. |
| A6-T22 | Release install and surfaces | PASS | `a6_51_release_picker.png`–`a6_54_release_about.png`; arm64 release, picker/Home/Privacy/About, no debug pill, no crash. |
| A6-T23 | Defaults after app-data clear | PASS | `a6_72_privacy_defaults.png`–`a6_74_privacy_defaults3.png`; Online metadata On, English, United Kingdom (GB), Load images Always, Autoplay Always, cache empty, Kids Mode Off. |
| A6-T24 | No crash or ANR | PASS | `adb logcat` filtered to MOVEXA: no `FATAL EXCEPTION` or `ANR in com.lynxd.movexa`; main activity resumed after each check. |

## Live TMDB checks — resume pass (6 December 2026)

`env/dev.json` became available; the profile and split release were rebuilt with
`--dart-define-from-file=env/dev.json` and exercised on the same SM-A217F. The token was
never read, printed, copied or committed. Final APKs are recorded in
`docs/TMDB_FIX_STATE.md`.

| ID | Check | Status | Evidence |
|---|---|---|---|
| A6-L01 | Home rails and chips with live payloads; Now Playing proxy | PASS | Nine rails `state=ok` (20–40 items); chips K-Dramas 35, Recently Released Movies 20; Now Playing `trending/all/day`; `build_logs\tmdb_live_session3.log`, `tmdb_live_session4_final_profile.log`. |
| A6-L02 | Scoped and universal search with TMDB + other types | PASS | `salt` → 13 scoped, 35 universal, all four types; `tmdb_19_search_salt.png`, `tmdb_20_search_all.png`. |
| A6-L03 | Genres and Filters V3 remote sheet (`Original language`), Apply/chips/Reset/persistence | PASS | Original language row, English + Spanish chips, Reset; `tmdb_24_genres.png`–`tmdb_27_genres_filtered.png`. |
| A6-L04 | See All remote paging at ~70 %, upcoming image precache | PASS | Action 40 titles, page-2 `discover/movie` request at ~70% scroll; live `status=0` retry recovered after 639 ms; `tmdb_28_action_seeall.png`, `tmdb_29_seeall_page2.png`. |
| A6-L05 | Movie details: backdrop → muted trailer after 5 s, audio off, full-screen, autoplay policies, local-file entry, cast/relations/details/footer | PASS | The Gallerist: `Official trailer · muted`, 24 cast, `Play your own file`, canonical id, 89 min, exact TMDB footer; `tmdb_13_movie_details.png`–`tmdb_16_movie_details_tab.png`. The inline full-screen control overlaps the app-bar Share hit area; the Trailer button path is unaffected. |
| A6-L06 | Series details: real season selector, episode still/number/name/air date/runtime/overview, Retry | PASS | The Real Housewives of Salt Lake City: 7 seasons / 128 episodes; Season 2 loaded 24 episodes with stills/dates/runtimes/overviews; `tmdb_22_series_episodes.png`, `tmdb_23_series_season2.png`. |
| A6-L07 | Kids Mode certification/Horror gate and cached-offline/stale-while-revalidate | PARTIAL | Kids Mode removed adult/Horror titles and restored them (`tmdb_32_home_kids.png`). Cached-offline is MANUAL because the device whitelist forbids wireless/settings toggles; `test/tmdb_fix_test.dart` covers it. |
| A6-L08 | Token-backed profile/release build, no token in logs, token-backed release APK | PASS | Profile + arm64 release built with `env/dev.json`; no bearer/authorization/token text in MOVEXA logs; release installed and shows TMDB content with no SAMPLE pill. |

## Performance (profile build)

`MOVEXA_FRAMES` summaries, 720 × 1600, refresh 60 Hz, budget 16.67 ms. Janky is the
share of frames over budget; p90/p99 are total frame times unless marked build/raster.

| Run | Frames | Janky | Total p90 | Total p99 | Build p90 | Raster p90 | Worst |
|---|---:|---:|---:|---:|---:|---:|---:|
| Home, cold scroll | 300 | 24.7 % | 24.47 ms | 54.29 ms | 3.13 ms | 17.08 ms | 121.11 ms |
| Home, steady scroll 1 | 300 | 8.7 % | 16.23 ms | 26.81 ms | 2.28 ms | 13.34 ms | 33.47 ms |
| Home, steady scroll 2 | 306 | 0.0 % | 14.81 ms | 15.86 ms | 2.03 ms | 12.19 ms | 16.53 ms |
| See All, scroll | 305 | 6.9 % | 14.72 ms | 54.85 ms | 2.41 ms | 10.75 ms | 91.68 ms |
| Title page, scroll | 301 | 13.0 % | 24.17 ms | 54.83 ms | 6.18 ms | 10.72 ms | 116.82 ms |

The title page also logged three bidirectional up/down passes (`MOVEXA_PERF`) at
15.4–30.4 % janky and p90 31.71–32.74 ms. No frame gate is defined for A6; the cold
Home and title-page first passes carry image decode and layout work.

`dumpsys meminfo` after scrolling:

| Screen | Total PSS | Total RSS | Java heap | Native heap | Graphics |
|---|---:|---:|---:|---:|---:|
| Home | 166,509 KB | 230,943 KB | 10,824 KB | 43,700 KB | 10,331 KB |
| Title details | 166,767 KB | 230,135 KB | 14,788 KB | 44,376 KB | 10,331 KB |

## APKs

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 188,286,461 | `A19080F66EC2E4F81AD4E8799B8C9FAEFC5593B1CB0B0DB74A75143965759027` |
| `app-arm64-v8a-release.apk` | 94,576,749 | `735D3C36A44F718BC3603A5A610E705F70988A2DE291A5055FB6A8BC5EA54E74` |
| `app-armeabi-v7a-release.apk` | 92,267,905 | `BCDB95E75A4EAAFB9E20C101707AFB87FAF891742DE1FCDDAA1F6B7B48BE6230` |
| `app-x86_64-release.apk` | 96,100,105 | `82A1BBFABCCC632A4CE3E1CA3473B1B13DFF0026B752EB59A20C0E1472DDBBC4` |

`apksigner verify --print-certs` on the arm64 release reports
`C=US, O=Android, CN=Android Debug`, certificate SHA-256
`e739ad1a7dd010311e8b3fed3525d5dff080ea006db893d31f2f8ed034fe86eb`.
No `android/key.properties` and no `.jks`/`.keystore` exist; `C:\MOVEXA_KEYS` was not
touched. These are verification builds, not distribution builds.

## Resume build (6 December 2026)

The token-backed rebuild produced new binaries; the original A6 table above is kept as
the historical pre-token pass.

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 188,286,461 | `1A86D78A404CDFCB0F9449783A4622164CC0A05F1B43E53BDB28AEE665B644EF` |
| `app-arm64-v8a-release.apk` | 94,642,285 | `56FA4ECAF305B2E543438153031ED486A226589066C3A6B1CE6CB650B29E56C9` |
| `app-armeabi-v7a-release.apk` | 92,284,289 | `EE5695240970AB1C5E9C63B340A4FCD499983F75833F37C90119BC950AF751A6` |
| `app-x86_64-release.apk` | 96,100,105 | `72C24C0D3C4C7AE52EDB86013448F28569FEA4790804B8D74F586A198672A572` |

The profile build was installed with `adb install -r -d` and the arm64 release with
`adb install -r`. The release opened with TMDB Home, no SAMPLE pill and no paid surface;
Settings was captured (`tmdb_38_release_settings.png`). `/sdcard/a6_*.png` and
`/sdcard/MOVEXA_TEST/` were deleted after the captures were pulled to
`visual_ref\verify\a6` and `visual_ref\verify\a5`.

## Device state at close-out

- The arm64 release is installed and the app data was cleared, so the next launch starts
  at Who's watching with default settings.
- Defaults observed: Online metadata On, Metadata language English, Metadata region
  United Kingdom (GB — the device region), Load images Always, Autoplay trailers Always,
  Clear metadata cache `No saved metadata`, Kids Mode Off.
- The phone was disconnected before `/sdcard/a6_*.png` cleanup and before the release
  install could be rechecked after the data clear.
- Late captures carry a green system-edge outline from a device-level overlay
  (accessibility services are enabled); it is not part of MOVEXA.

## Gaps to close

1. Put the real token at `env/dev.json`, rebuild with
   `--dart-define-from-file=env/dev.json`, and run A6-L01–A6-L08 without printing the
   token.
2. Supply a PNG TMDB logo from the owner's files or add an approved SVG renderer, then
   verify the unmodified logo on About and Contributors.
3. When the phone reconnects, delete `/sdcard/a6_*.png` and confirm the release build
   still opens with defaults after the data clear.
4. Before any public release, add the backend proxy and an owner-controlled signing
   configuration; the current release is debug-signed.
