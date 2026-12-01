# Batch A — device checks

**Date:** 1 December 2026
**Device:** Samsung SM-A217F (Galaxy A21s), Android 12 / SDK 31, 720 × 1600 px, density 280 (≈411 × 860 dp), 1.5 GB free on `/data`.
**Build:** profile APK `build\app\outputs\flutter-apk\app-profile.apk`, 110,299,358 bytes, SHA-256 `04D079AF12BD782C010D2BE400B844F2B8CEBBF7A93ACBC1CE105410AE0049CB`.
**Install:** `adb install -r -d app-profile.apk` succeeded. The downgrade flag was required because the phone carried a higher versionCode; see BA-D36.
**Frame recorder:** `MOVEXA_FRAMES` present in the profile `libapp.so`, absent from the arm64 release `libapp.so`.
**Status:** device work stopped at the user's request after the phone dropped off USB a second time. Checks below record what was measured; the rest is marked MANUAL (user checked by hand) or BLOCKED.

## Evidence kept outside git

All captures are in `D:\MOVEXA\visual_ref\verify\`:

| File | What it shows |
|---|---|
| `launch.mp4` (+ `launch_contact_sheet.jpg`, `launch_fine_sheet.jpg`, `launch_splash_sheet.jpg`) | 8 s cold-start screenrecord, 477 frames, 12-frame contact sheets and two finer sheets around the splash/fusion |
| `home.png` / `home2.png` | first launch content-language sheet; Home after choosing English |
| `home_movies.png`, `home_movies_top.png`, `home_ms2.png` | Anime Home and Movies & Series Home; Streaming services row and neutral provider tiles |
| `switcher.png` | section switcher: Anime, Movies & Series, Manga, Novels, Senpai; no Songs or Visuals |
| `notifications.png`, `notifications2.png`, `notif_empty.png` | S14 inbox, read state and empty/restore state |
| `ui_*.xml` | `uiautomator` dumps used for the bounds quoted below |

The on-phone test folder `/sdcard/MOVEXA_TEST/` was **not** deleted because the device disconnected before cleanup. Delete it on the next connection; the list above is the only test data written.

## Measured checks

| Check | Status | Evidence / measurement |
|---|---|---|
| CR-25 cold-start sequence | PASS | 477-frame recording. Black startup, X arrives/fuses with red slash, accent glow pulse, hold, zoom, then Who's watching. X visible at frame 255, Who's watching at frame 433 (≈2.97 s including startup/first-frame delay; the widget timing test asserts the 2.60 s envelope). |
| CR-25 system splash | PARTIAL | Android 12 `LaunchTheme` defines `windowSplashScreenAnimatedIcon=@drawable/launch_mark`, but frames 132–247 are pure black; the splash X was not captured by `screenrecord`. Re-check with `screencap` on the next device session. |
| CR-25 reduce motion / Off / Short | MANUAL | Widget-tested only; not switched on the device. |
| CR-26 Who's watching layout | PASS | `ui_whos_watching.xml`: title bounds y 687–750, tagline y 771–803 (12 dp gap), You x 127–323, Add x 397–593 (74 px = 42.3 dp gap), Login pill x 178–542. Saved avatar and the name "You" render on cold start. |
| CR-26 rotating backgrounds | PARTIAL | Two frames 45 frames apart (≈0.75 s) show the same picture; the 6–8 s rotation was not sampled. User manual look confirmed the screen. |
| CR-27 Home order and Streaming row | PASS | Movies & Series: hero → Schedule & lists/Genres → Streaming services → rails. Provider tiles show neutral letters N/P/D/J/H, no third-party artwork. `home_ms2.png`, `ui_home_ms2.xml`. |
| CR-27 provider page / See All | MANUAL | Not opened before the USB drop. Widget tests cover both. |
| CR-27 gating | PASS | Anime Home has no Streaming services; after switching to Movies & Series it appears. |
| CR-28 progress store | PARTIAL | My List shows "Midnight Transit" at 68 %, but Home showed no Continue Watching row. The 68 % comes from a legacy history row; the new progress store is only written on a resume/play, so an old history-only entry does not populate Continue. Widget tests seed `ProgressEntry` rows and pass. |
| CR-29 rails | PARTIAL | Anime end shows "Anime Movies" and "Recommended For You"; Movies & Series shows "Trending Now". Full nine-rail count and Customise Home were not measured on device. |
| CR-29 filter sheet | MANUAL | Widget-tested on See All, Genres, Search and provider pages. |
| CR-30 first-launch language sheet | PASS | Sheet appeared once after entering Home from Who's watching: searchable, Common languages first, native names (हिन्दी, 日本語, 한국어, 中文, Español, Français, Deutsch, Português), English selected, Skip above the list. `home.png`. Choice persisted after tapping English. |
| CR-30 badges and title suffix | PASS | Home posters: rating top-left (`8.7`), `English`/`SUB` top-right, title suffix `[English]` under every available title. `home2.png`, `home_ms2.png`. |
| CR-31 profile lift | MANUAL | User manual look; widget test asserts the 5 % band and unchanged banner at 390×844 and 360×640. |
| CR-32 shared scaffold / look | MANUAL | User manual look; `docs/DESIGN_AUDIT.md` and widget tests cover the shared blocks and exceptions. |
| CR-33 appearance | MANUAL | User manual look; widget tests cover accents, palettes, contrast, glass, typography and persistence. Light-theme legibility was not captured. |
| CR-34 Settings | MANUAL | User manual look; widget tests cover search, previews, resets and persistence. Device Settings was not opened. |
| S14 Notifications | PASS | Local-fixture banner, Today/Yesterday groups, unread rows, Mark all read, Inbox options → Clear inbox → confirmation, empty state with Restore local samples. Deep link is widget-tested. |
| S80 Privacy Centre | UNVERIFIED-ON-DEVICE | Implemented and widget-tested; not opened on the phone. |
| S84 Import / export | UNVERIFIED-ON-DEVICE | Implemented and widget-tested; not opened on the phone. |
| S74 Tokens & Premium | UNVERIFIED-ON-DEVICE | Implemented and widget-tested; not opened on the phone. |
| S52 Streaming services grid | PARTIAL | Row and neutral tiles measured; See All grid not opened. |
| S91 provider page | UNVERIFIED-ON-DEVICE | Implemented and widget-tested; not opened on the phone. |

## Regression subset (DEVICE_TEST_41 T-checks)

| T | Status | Evidence / note |
|---|---|---|
| T-01 device and install | PARTIAL | Authorised device, model/Android/resolution/density/free space captured; profile install succeeded. The About build stamp was not read. |
| T-02 cold start | PASS with caveat | Split/fuse/glow/hold/zoom and Who's watching captured; system-splash X not captured (see CR-25 PARTIAL). |
| T-04 Who's watching | PARTIAL | Layout and saved avatar measured; background rotation not sampled. |
| T-05 You opens Home | PASS | Tapping You rendered Home and the language sheet. |
| T-06 Home hero | PASS | Hero starts at y=0 behind the status bar; its content/fade region ends at y≈787 of 1506 (0.52), inside 0.50 ± 0.03. |
| T-09 dock collapse | MANUAL | Not measured before disconnect. |
| T-10 section popup | PASS | Exactly Anime, Movies & Series, Manga, Novels, Senpai. |
| T-11 type switching | PARTIAL | Anime → Movies & Series changed the hero and revealed Streaming services; persistence across force-stop not re-tested. |
| T-12 Search scoping | MANUAL | Not run. |
| T-14 My List | PARTIAL | Opened on the active type; All/Anime/Movies/Manga/Novels and All/Watching/Plan/Completed/Dropped chips visible; cross-type custom-list isolation not re-tested. |
| T-16 Profile tab | MANUAL | User manual look. |
| T-17 profile switch | MANUAL | Not run. |
| T-19 Kids Mode | MANUAL | Not run. |
| T-20 Settings | MANUAL | Not run on device. |
| T-22 profile performance | PARTIAL | Home, My List and S14 measured; other scenarios not run. Table below. |
| T-23 release sanity | BLOCKED | Phone disconnected before the arm64 release install; release APK built. |
| T-24 stability | UNVERIFIED | Logcat was not collected over the whole run; no crash was seen while the app was foreground. |

## Profile performance (MOVEXA_FRAMES, 60 Hz, budget 16.67 ms)

| Surface | Frames | Build p50/p90/p99 | Raster p50/p90/p99 | Total p50/p90/p99 | Janky % | Worst ms | PSS |
|---|---|---|---|---|---|---|---|
| Home scroll | 304 | 1.32 / 15.67 / 37.68 | 12.28 / 18.55 / 25.43 | 15.21 / 34.96 / 52.27 | 43.4 % | 62.09 | 149,909 KB |
| My List scroll | 305 | 2.24 / 17.10 / 35.15 | 12.42 / 19.79 / 24.76 | 15.94 / 35.61 / 50.03 | 45.6 % | 70.32 | 150,046 KB |
| S14 inbox | 28 | 4.91 / 41.87 / 47.99 | 6.64 / 8.96 / 16.06 | 14.27 / 49.42 / 65.22 | 39.3 % | 65.22 | — |
| Home/route settle window | 300 | 2.95 / 20.95 / 34.20 | 12.82 / 20.17 / 24.48 | 18.63 / 36.56 / 47.90 | 57.0 % | 51.24 | 149,909 KB |

Release comparison: **BLOCKED**. No `dumpsys gfxinfo`/PSS release run was possible.

## What to fix before the next device pass

1. Reconnect USB, keep the phone unlocked, confirm `adb devices -l` lists `RZ8N824RNGF` as `device`.
2. Install the arm64 release APK with the same `-r -d` flag and repeat Home, My List and S14 for the release comparison.
3. Open S80, S84, S74, S52 and S91 and record screenshots/dumps; measure the remaining heavy screens (Search, Home → detail, dock collapse).
4. Sample the system splash with `screencap` in the first 2 s; sample two Who's watching screenshots 6–8 s apart for the rotating background.
5. Run the MANUAL provider-page, filter-sheet, Light-theme, Reset-all and gallery items.
6. `adb shell rm -rf /sdcard/MOVEXA_TEST` after pulling captures.
