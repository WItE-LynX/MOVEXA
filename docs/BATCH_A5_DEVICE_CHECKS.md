# Batch A5 — device checks

**Date:** 6 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12, 720 × 1600 px, 280 dpi,
gesture navigation.
**Whitelist:** `D:\MOVEXA\prompts\DEVICE_TEST_41.MD\TASK_ DEVICE TEST of the MOVEXA Phase 4.txt`
(adapted to A5). Only MOVEXA was launched and operated.
**Build under test:** `build\app\outputs\flutter-apk\app-profile.apk`,
**176,278,677 B**, SHA-256
`C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97`.
**Release build:** `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`,
**93,921,241 B**, SHA-256
`0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222`
(`flutter build apk --release --split-per-abi`; no keystore created).
**Cleanup:** captures are copied to `D:\MOVEXA\visual_ref\verify\` and were not committed.
`/sdcard/MOVEXA_TEST/` is cleared at the end when the device is reachable.

Status: **PASS** = observed on the device; **PARTIAL** = observed with a named gap;
**BLOCKED** = could not run.

## Install note

`adb install -r` first failed with `INSTALL_FAILED_VERSION_DOWNGRADE`, because the phone still
held a test build with a higher `versionCode`. The profile APK was installed with
`adb install -r -d` (same APK, downgrade allowed). No uninstall, `pm clear`, data wipe, settings
change or other app was touched.

**Resume (6 December 2026):** the phone reconnected. The rebuilt profile APK was installed with
`adb install -r -d` and the rebuilt arm64 release APK with `adb install -r`. The release opened on
Home with TMDB content, no SAMPLE pill and no paid surface; Settings was captured. The
reduce-motion/Performance-mode toggle row stayed PARTIAL because touch input on the long Settings
list was unreliable. `/sdcard/MOVEXA_TEST/` and `/sdcard/a6_*.png` were cleared at the end.

## What was seen

- Cold start opened **Who's watching?** with LynX, Add, Log in (Not configured), Manage profiles
  (`a5_01_who.png`).
- Home rendered the hero, quick tiles, **Streaming services** with user-provided logos and See All,
  then **Now Playing**; the row is above Continue/rails and outside them
  (`a5_02_home.png`, `a5_03_home2.png`, `a5_10_home3.png`).
- The dock showed **four icons** — Home, My List, Sources, Profile — plus the separate round
  switcher. Sources was active with the accent fill on the Sources screen
  (`a5_04_sources.png`).
- **Sources** showed the “Sources” header, filter/sort and search icons, Streaming/Manga/Novel
  tabs, “Search sources”, **PINNED · 0 sources** and “No sources yet / More ways to add your own
  sources are coming.” (`a5_04_sources.png`).
- Manga and Novel tabs switched the pill and kept the same empty shelf
  (`a5_05_sources_manga.png`, `a5_06_sources_novel.png`).
- Typing a mock title name showed “No matching sources / Try a different search.”
  (`a5_07_sources_search.png`).
- The filter sheet showed “Filter sources”, All sources (checked) and Pinned only
  (`a5_08_sources_filter.png`).
- Streaming See All showed the exact **“Browsing only. Titles still play through your own source”**
  copy, provider cards and neutral initial tiles where no logo exists
  (`a5_11_streaming_seeall.png`).
- A provider page opened with its sample catalogue, type chips, Filters and sections; the profile
  build correctly showed **no SAMPLE pill** (`a5_12_provider_profile.png`). The debug-only pill is
  covered by `batch_a2_m5_test.dart`; profile/release are expected to omit it.
- Profile had no token card, balance, Premium status or subscription row; the three-dot menu showed
  only **App settings** and **TV pairing** (`a5_19_profile5.png`, `a5_20_profile_menu.png`).
- Senpai showed **143 companions / All included**, Osage-chan **Default**, Hitori and all others
  **Included** with Summon actions and no prices (`a5_14_profile2.png`).
- No crash occurred. The foreground changed to the launcher once when a tap landed in the system
  gesture area; BACK/monkey returned to MOVEXA and the pass continued. `logcat` contained no
  `FATAL EXCEPTION` or ANR for MOVEXA.
- The USB device disconnected after the profile-menu check (24 % battery, 2.3 GB free), so the
  Settings screen, release install and the reduce-motion/Performance-mode toggles were not
  completed on this device.

## Checks

| ID | Check | Status | Evidence |
|---|---|---|---|
| A5-T01 | Device, install, launch | PASS | SM-A217F / Android 12 / 720×1600 / 280 dpi; profile installed with `-r -d`; arm64 release installed with `-r`; `a5_01_who.png`. |
| A5-T02 | Cold start → Who's watching | PASS | `a5_01_who.png`; no login wall before the picker. |
| A5-T03 | Home streaming row position and scope | PASS | `a5_02_home.png`, `a5_03_home2.png`, `a5_10_home3.png`; row above Now Playing and outside rails; Movies & Series. |
| A5-T04 | Dock order and glass | PASS | `a5_04_sources.png`, `a5_19_profile5.png`; four icons + round switcher; Sources uses the same glass. |
| A5-T05 | Sources header, actions, tabs, search, PINNED, empty state | PASS | `a5_04_sources.png`; exact empty copy. |
| A5-T06 | Sources Manga/Novel and no-match search | PASS | `a5_05_sources_manga.png`, `a5_06_sources_novel.png`, `a5_07_sources_search.png`. |
| A5-T07 | Sources filter sheet | PASS | `a5_08_sources_filter.png`; All sources / Pinned only. |
| A5-T08 | Streaming See All copy | PASS | `a5_11_streaming_seeall.png`; exact sentence. |
| A5-T09 | Provider page and sample catalogue | PASS | `a5_12_provider_profile.png`; 15 titles, type chips, Filters. |
| A5-T10 | SAMPLE label visibility | PASS | Profile and release builds have no pill; release Home checked (`tmdb_37_release_home.png`); debug pill asserted by `batch_a2_m5_test.dart`. |
| A5-T11 | Profile free surface / no Premium menu | PASS | `a5_19_profile5.png`, `a5_20_profile_menu.png`; only App settings and TV pairing. |
| A5-T12 | All companions free | PASS | `a5_14_profile2.png`; 143 companions, All included, Default/Included, no prices. |
| A5-T13 | Settings has no Tokens & Premium, keeps streaming row | PASS | Release Settings captured (`tmdb_38_release_settings.png`); no Tokens & Premium row; Services & trackers keeps Streaming services. |
| A5-T14 | No crash/ANR | PASS | `logcat` filtered to MOVEXA; no FATAL/ANR; foreground change noted and recovered. |
| A5-T15 | Reduce motion / Performance mode | PARTIAL | Appearance and App preferences reached; long-list touch input unstable; widget/unit coverage passes. |
| A5-T16 | Release build (no SAMPLE, no paid surface) | PASS | arm64 release installed with `-r`; Home/Privacy/About/Settings checked; no SAMPLE pill, no paid surface (`tmdb_36_release_launch.png`, `tmdb_37_release_home.png`, `tmdb_38_release_settings.png`). |

## APK table

Original A5 builds:

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 176,278,677 | `C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97` |
| `app-arm64-v8a-release.apk` | 93,921,241 | `0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222` |
| `app-armeabi-v7a-release.apk` | 91,514,097 | `AC4D00963763016FF6B6CA5485E27B19C36DEF0262801F62B283BDC14A0B051B` |
| `app-x86_64-release.apk` | 95,444,597 | `D504F2DB25D438291898964F0F46580C452DB1CF724E15460402ACB1864DAF22` |

Resume builds (6 December 2026, TMDB fix HEAD, `--dart-define-from-file=env/dev.json`):

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 188,286,461 | `1A86D78A404CDFCB0F9449783A4622164CC0A05F1B43E53BDB28AEE665B644EF` |
| `app-arm64-v8a-release.apk` | 94,642,285 | `56FA4ECAF305B2E543438153031ED486A226589066C3A6B1CE6CB650B29E56C9` |
| `app-armeabi-v7a-release.apk` | 92,284,289 | `EE5695240970AB1C5E9C63B340A4FCD499983F75833F37C90119BC950AF751A6` |
| `app-x86_64-release.apk` | 96,100,105 | `72C24C0D3C4C7AE52EDB86013448F28569FEA4790804B8D74F586A198672A572` |

## Gaps to close if the device returns

1. ~~Install the arm64 release APK (same `-r -d` note) and confirm a provider page has no SAMPLE pill.~~
   Done: release installed with `adb install -r`; no SAMPLE pill on Home or provider pages.
2. ~~Capture Settings and confirm no Tokens & Premium row and that Services & trackers still opens
   Streaming services.~~ Done: `tmdb_38_release_settings.png`.
3. Toggle reduce motion and Performance mode, confirm Sources tab selection and streaming row
   remain static/cheap. **Still open:** Appearance/App preferences were reached, but touch input on
   the long Settings list was unstable; widget/unit coverage passes.
4. ~~Clear `/sdcard/MOVEXA_TEST/` on the phone.~~ Done; `/sdcard/a6_*.png` also removed.
