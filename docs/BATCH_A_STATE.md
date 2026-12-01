# Batch A — state

**Updated:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Position:** STEP 0 DONE. STEP 1 DONE. STEP 2 M1–M5 DONE. STEP 3 PARTIAL: device checks and captures collected until the USB dropped a second time; user then asked to stop device work. STEP 4 DONE: `docs/BATCH_A_REPORT.md` and `docs/SESSION_HANDOFF.md` written. Batch B NOT started.

## Baseline

| Item | Value |
|---|---|
| Tagged commit | `a658589` — `docs: Phase 4.1 device test report (T-01..T-24)` |
| Tag | `phase4.1-baseline` |
| App backup | `D:\MOVEXA_BACKUPS\app_pre_batchA_2026-12-01.zip` (323,323,674 bytes) |
| App SHA-256 | `66735149D754B6D33C9C7FF91FF450CA56651EC1F5178EEB10725F41F21D3074` |
| SPEC_V2 backup | `D:\MOVEXA_BACKUPS\SPEC_V2_pre_batchA_2026-12-01.zip` (227,344 bytes) |
| SPEC_V2 SHA-256 | `C97FDC5863FEAF0F59E047AC146579B420D325B54CAC0358076EAE34BB7A4CC3` |
| App zip contents | 2,836 entries; no `build/`, no `.dart_tool/`, no keystore or `key.properties` (only `android/key.properties.example`) |

## STEP 0 — Baseline and fixes: DONE

| Item | Status | Evidence |
|---|---|---|
| Tag `phase4.1-baseline` | DONE | `git tag --list` shows the tag on `a658589` |
| Backups + SHA-256 | DONE | table above; zips verified with `ZipFile` entry scan |
| F1 Home top bar after tab switch | DONE | `HomeScreenState.onTabShown()` called by `RootShellState._onTabSelected`; offset-0 guard in `_onScroll`; test `returning to the Home tab restores a hidden top bar` |
| F2 manga reader top bar overlap | DONE | PageView padded below `AppSizes.readerTopBarHeight`; test `manga page view starts below the fixed top bar` |
| F3 novel reader bottom overlap | DONE | 136 dp inset reserved in the scroll padding; test `novel scroll reserves the fixed bottom control bar`; decision BA-D02 |
| F4 profile frame-timing recorder | DONE | `lib/core/diagnostics/frame_timing_recorder.dart`; p50/p90/p99 build + raster, janky %, `MOVEXA_FRAMES`; `docs/FRAME_TIMING.md` |
| F4 release compile-out proof | DONE | `MOVEXA_FRAMES` FOUND in `app-profile.apk` (`lib/*/libapp.so`), ABSENT in `app-arm64-v8a-release.apk` |
| `flutter analyze` | DONE | 0 issues |
| `flutter test` | DONE | 131 tests passed |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` |
| Profile APK | DONE | `build\app\outputs\flutter-apk\app-profile.apk` (103,069,594 bytes) |
| Release split APKs | DONE | `app-armeabi-v7a-release.apk`, `app-arm64-v8a-release.apk`, `app-x86_64-release.apk` |
| Milestone commit | DONE | `batch A: baseline and fixes` |

## STEP 1 — Plan and spec: DONE

| Item | Status | Evidence |
|---|---|---|
| A/B classification | DONE | `docs/BATCH_A_PLAN.md` §1 |
| CR-25–CR-34 recorded | DONE | `SPEC_V2/12_CHANGE_REQUESTS.md`; 34 CR rows |
| S91 Streaming provider | DONE | new spec; register counts 91 files / 85 active / 6 archived / 19 new |
| Decisions | DONE | `SPEC_V2/00_DECISIONS_LOCKED.md` §8, D-TOK-46–55 |
| Counts | DONE | `00_README.md` §6; 85 register rows match 85 active files |
| Spec commit | DONE | `82fc973` — `batch A: plan and change requests` |
| Milestone plan | DONE | `docs/BATCH_A_PLAN.md` M1–M5 + verification |

## STEP 2 — M1 launch and Who’s watching: DONE

| Item | Status | Evidence |
|---|---|---|
| CR-25 split launch mark | DONE | `lib/features/startup/launch_mark.dart`: hand-off X, two clipped halves arrive, 1.0→1.08 pop, accent glow, 2.5 dp shake for 120 ms, hold, 1.2× zoom |
| CR-25 Full / Short / Off | DONE | `LaunchAnimationMode`; Full 2,600 ms, Short 1,400 ms, Off/static 1,600 ms; `AppDurations.launchFull/Short/Static` |
| CR-25 reduce motion | DONE | Single fade of the final X; no split, glow, shake or haptic |
| CR-25 warm resume | DONE | Pause/resume during the launch surfaces routes straight to Who’s watching without replaying |
| CR-25 haptic | DONE | One tick when progress crosses the impact boundary; frame-drop safe; honours `hapticsEnabled` |
| CR-25 setting migration | DONE | Old boolean true→Full, false→Off; explicit stored mode wins; backup export/import keeps both keys |
| CR-26 title and tagline | DONE | Title 33 sp / w600; tagline `AppStrings.tagline` 12 dp below; `profile-tagline` key |
| CR-26 You/Add gap | DONE | 42 dp vs old 32 dp (+31 %); `profile-tile-gap` key |
| CR-26 glass Login pill | DONE | Blur + gradient border, login icon, “Log in”, static “Not configured” hint, press scale, semantics label |
| CR-26 saved identity | DONE | Picker reads `profileName`, `profileInitials`, `profileAvatarPath`; missing file falls back to initials |
| CR-26 backgrounds | DONE | All 60 user pictures bundled as 1080 px WebP q80, 8,545,886 B (8.15 MB); originals untouched |
| Re-runnable optimiser | DONE | `tools/optimize_backgrounds.py` regenerates WebPs, `profile_background_assets.g.dart`, `PROFILE_BACKGROUND_MANIFEST.json` and the `ASSET_INDEX.md` section |
| Tests | DONE | 149 passed, including `batch_a_m1_test.dart`, rewritten `startup_test.dart`, profile picker/settings updates |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,291,452 bytes) |
| Milestone commit | DONE | `batch A: M1 launch and who's watching` |

## STEP 2 — M2 home, rails and language: DONE

| Item | Status | Evidence |
|---|---|---|
| CR-29 nine named rails | DONE | `lib/core/content/rail_catalogue.dart`: exactly nine unique rails per type with the requested names; `phase4_m2_test.dart` covers counts, per-type order and the Phase 3 five-row migration |
| CR-29 Customise Home | DONE | Show/hide and reorder per type; fixed Hero, Continue and (Movies & Series only) Streaming rows listed above the editable rails |
| CR-29 shared filter sheet | DONE | `lib/core/content/content_filters.dart`: Language, Origin, Release presets + custom years, Sort, removable chips, Reset, count and filtered empty state |
| CR-29 filter wiring | DONE | Same sheet on See All, Genres, Search results and provider pages; `batch_a_m2_test.dart` opens each one |
| CR-29 mock model | DONE | `MediaTitle` origin, release date, dub/subtitle/translation languages and provider ids; 24 titles updated |
| CR-30 first-launch sheet | DONE | Searchable 25 common languages first, native names, one choice, Skip, persisted `content_prefs.languageChosen`; shown once from Home |
| CR-30 Settings entry | DONE | Settings > Content language screen + Settings search row; choice persists |
| CR-30 badges | DONE | Rating top-left, language/DUB/SUB top-right, saved bottom-left; shared widgets in `poster_badges.dart` |
| CR-30 title suffix | DONE | ` [Language]` only when available; `PosterTitleText` measures the suffix so it stays visible; applied to rails, See All, My List, provider pages, detail header and list rows |
| CR-30 varied availability | DONE | Mock titles include Hindi dubs, subtitle-only titles and titles with no translation; rule tests cover every branch |
| CR-28 progress store | DONE | Per-profile/per-title `ProgressEntry` with type, unit, percent, position/chapter/page and updatedAt; persisted in `progress_prefs.entries` |
| CR-28 Continue row | DONE | 5–95 % only, current type only, hidden when empty, label per type, wide cards with progress bar, tap resumes, long-press removes with confirmation |
| CR-28 writers + seed | DONE | Manga/novel readers save chapter/page; detail saves the video position; debug-only seed helper in Settings > Developer tools |
| CR-27 Home order | DONE | Hero → Schedule/Genres → Streaming services → Continue Watching → rails |
| CR-27 providers | DONE | 12 local mock providers, neutral gradient tiles with initials, optional `user_assets/streaming_logos`; Home row, S52 grid, S91 provider page with type chips, filters, new releases/more, loading and empty states |
| CR-27 gating | DONE | Row, Settings tile and provider surfaces only in Movies & Series; provider pages intentionally show their own types |
| Tests | DONE | 178 passed; `batch_a_m2_test.dart` adds 29 CR-27–CR-30 tests |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,360,051 bytes) |
| Milestone commit | DONE | `92a2a7e` — `batch A: M2 home, rails and language` |

## STEP 2 - M3 design and theme: DONE

| Item | Status | Evidence |
|---|---|---|
| CR-31 identity lift | DONE | `AppSizes.profileTabLiftFraction = 0.05`; banner geometry unchanged; tests at 390x844 and 360x640 in `batch_a_m3_test.dart` |
| CR-32 audit | DONE | `docs/DESIGN_AUDIT.md`: shared blocks, spacing/header contract, screen-by-screen retrofit, effect governance and the intentional full-bleed exceptions |
| CR-32 shared blocks | DONE | `AppPageScaffold`, `AppSectionHeader`, `AppRefreshIndicator`, shared `SettingsPage`/card/tile/segmented, `showAppSheet`/`showAppDialog`, `AppEmptyView`/`AppLoadingView`/`AppErrorView`/`SkeletonBox`, `PressScale` |
| CR-32 retrofit | DONE | All standard pages use `AppPageScaffold` or `SettingsPage`; dock tabs/readers/trailer/launch stay full-bleed and are listed in the audit |
| CR-32 effects | DONE | Page entrance, press scale, animated segmented/chips, skeleton shimmer, custom refresh, existing hero/shared-element/parallax; all gated by reduce motion, Animation level and Performance mode |
| CR-33 accents | DONE | 24 named presets (8 kit + 16 new), HSV + hex picker, gradient accent applied to the preview and selected segments; dynamic option falls back to the custom accent |
| CR-33 modes | DONE | System / Light / Dark / AMOLED / Dim; complete light and dim palettes; `AppText` brightness mapping; contrast test |
| CR-33 surfaces | DONE | Glass / Flat / Elevated, Flat / Elevated / Outlined cards, Sharp / Default / Round / Extra round, poster corner scale, glass intensity + tint across dock/switcher/My List |
| CR-33 text and badges | DONE | Text scale through `MediaQuery.textScaler`, density through `VisualDensity`, bundled Inter / Nunito / Noto Sans list, badge accent switch |
| CR-33 preview and reset | DONE | Live preview card at the top of Appearance; every value persists; Reset Appearance restores defaults without touching profile/library data |
| Tests | DONE | 185 passed; `batch_a_m3_test.dart` covers lift, presets, palettes/contrast, persistence/reset, animation levels and the live preview |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,446,882 bytes) |
| Milestone commit | DONE | `cc865be` - `batch A: M3 design and theme` |

## STEP 2 - M4 settings: DONE

| Item | Status | Evidence |
|---|---|---|
| CR-34 reader list | DONE | `reader_settings_screen.dart`: manga direction/fit/theme plus 24 extended manga rows and novel font/spacing/margins/alignment/indent/bold/brightness/scroll/page-turn/volume/keep-screen-on/orientation/auto-scroll; live novel preview |
| CR-34 player list | DONE | `player_settings_screen.dart`: orientation, lock, gestures, seek, speed/list, skip intro/outro lengths, autoplay, resume, subtitles (size/colour/outline/background/position/delay), audio/subtitle language, aspect, controls hide, clock/battery/remaining, keep screen on, PiP/background play, quality, data saver, brightness/volume sensitivity |
| CR-34 app list | DONE | `app_preferences_screen.dart`: startup type/tab, Kids default, large tap targets, high contrast, bold text, sounds, app lock, incognito, cache limit/clear, UI language, Content language link |
| CR-34 search | DONE | Settings search matches title, subtitle and section; new pages are reachable; empty state and clear button |
| CR-34 icons/descriptions/previews | DONE | Section icons on the Settings index; every row has a description; index previews show current accent, player speed/quality, reader mode, startup/tab and poster style |
| CR-34 Reset this section | DONE | Shared `SettingsResetButton` label + confirmation; Reader resets typed and extended keys together; Poster cards reset added; no-op pages show no reset |
| CR-34 Reset all | DONE | `settings-reset-all` tile, `Reset all settings?` confirmation, cancel is a no-op; resets every settings group including all four Home types and app face |
| CR-34 reset scope | DONE | Reset never touches library, custom lists, profile identity/Kids flag, history, progress, recycle bin or recent searches; asserted in `batch_a_m4_test.dart` |
| CR-34 wired later | DONE | Interface sounds, biometric app lock, real cache clearing, PiP, background play and source quality are stored, shown and labelled "wired later" |
| CR-34 persistence | DONE | Generic `settings_prefs.*` store plus typed stores; fresh-controller tests read back player and reader values |
| SettingsTile layout fix | DONE | Replaced `ListTile` with an `Expanded` row; wide status pills no longer squeeze titles into one-character lines |
| Tests | DONE | 190 passed; `batch_a_m4_test.dart` adds 5 CR-34 tests (search/previews, navigation, player reset, reader reset, reset-all scope) |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,451,554 bytes) |
| Milestone commit | DONE | `batch A: M4 settings` |

## STEP 2 - M5 remaining local surfaces: DONE

| Item | Status | Evidence |
|---|---|---|
| S14 local inbox | DONE | `notifications_screen.dart`: fixture rows grouped Today/Yesterday/Earlier, unread dots, mark all read, per-item dismiss, clear inbox with confirmation, filtered empty state, restore samples, deep link to local detail; no push permission requested |
| S14 persistence | DONE | Read/dismissed ids in `notification_prefs.read` / `notification_prefs.dismissed`; survive Settings reset; restore clears both lists |
| S80 Privacy Centre | DONE | `privacy_centre_screen.dart`: local data summary, incognito switch, Clear history and Clear recent searches with confirmations and scoped effects; cache/app lock "wired later"; account export/delete deferred; no analytics statement |
| S84 import/export | DONE | `import_export_screen.dart` + `core/backup/local_transfer.dart`: schema-2 envelope parser, validation errors, paste/preview/count/conflict summary, additive merge by default, explicit replacement checkbox, import confirmation, empty envelopes blocked |
| S74 token hub | DONE | `tokens_premium_screen.dart`: prominent DEV ONLY banner, guest gate, signed-in/premium/offline mock scenarios, append-only mock ledger with paging and Earned/Spent filters, labels for deferred login/server; no purchase, price, currency, card or store link |
| Navigation | DONE | Routes `s14Subscriptions`, `s80PrivacyCentre`, `s84ImportExport`, `s74Tokens` implemented in the 76-route catalogue; `AppNavigator` resolves all four; Settings and Profile Premium entries open the real screens through `AppNavigator.push` |
| Tests | DONE | 206 passed; `batch_a_m5_test.dart` adds 16 tests (inbox, privacy, transfer parser/preview/merge/replace/UI, token scenarios, route resolution, Settings search) |
| `flutter analyze` | DONE | 0 issues |
| Debug APK | DONE | `build\app\outputs\flutter-apk\app-debug.apk` (177,523,130 bytes) |
| Milestone commit | DONE | `batch A: M5 remaining local surfaces` |

## STEP 3 - device checks: PARTIAL

| Item | Status | Evidence |
|---|---|---|
| Device check document | DONE | `docs\BATCH_A_DEVICE_CHECKS.md`: per-CR and per-surface checks, T-check subset, performance table, cleanup list |
| USB device | PARTIAL | Samsung SM-A217F, Android 12, 720x1600, density 280; `adb install -r -d` of the profile APK succeeded; the phone dropped off USB twice |
| Launch / Who's watching / language sheet | DONE | 477-frame `launch.mp4` and contact sheets; `ui_whos_watching.xml`; `home.png`; see device document |
| Home order / providers / badges / S14 | DONE | `home_ms2.png`, `ui_home_ms2.xml`, `notifications*.png`; see device document |
| Performance | PARTIAL | Home, My List, S14 and Home/route settle captured with `MOVEXA_FRAMES` + PSS; release comparison and remaining heavy screens blocked |
| Device-only screens | BLOCKED | S80/S84/S74/S52 grid/S91, provider page, filter sheet, Light theme, Reset all, profile lift look, gallery pickers, arm64 release install |
| Phone cleanup | BLOCKED | `/sdcard/MOVEXA_TEST/` still exists; delete on next connection |
| Commit | DONE | Device checks and report committed without captures |

## STEP 4 - report and handoff: DONE

| Item | Status | Evidence |
|---|---|---|
| Final report | DONE | `docs\BATCH_A_REPORT.md`: status by CR and by new surface, evidence, visual reference, deviations |
| Performance table | DONE | report and device document; profile APK, 60 Hz |
| Handoff | DONE | `docs\SESSION_HANDOFF.md` (under 250 lines) |
| Scans | DONE | 0 secrets, no Firebase, no keystores, 0 network refs, 0 raw hex/font sizes outside theme, no deferred UI |
| Final summary | DONE | Given in chat in the fixed order; STOP before Batch B |

## Next move

1. Reconnect the phone and confirm `adb devices -l` lists `RZ8N824RNGF` as `device`.
2. Run the blocked device checks in `docs\BATCH_A_DEVICE_CHECKS.md` (S80, S84, S74, S52, S91, provider/filter, Light theme, Reset all, profile lift, Search/Home-detail/dock, release comparison).
3. Pull captures, delete `/sdcard/MOVEXA_TEST/`, update the device document and report, commit without captures.
4. Do not start Batch B.

## Working tree

STEP 0, STEP 1, M1-M5, scan cleanups and STEP 4 docs are committed. Captures and `build_logs\` remain uncommitted by design.
