# Phase 1 decisions and assumptions

This file records every `[UNKNOWN]` or implementation judgement used in Phase 1. `[CONFIRMED]` behaviour
comes from the handoff; anything below is a documented Phase 1 choice, not recovered behaviour.

## Naming and scope

| ID | Decision | Why |
|---|---|---|
| P1-01 | The handoff's “Phase 1” (toolchain proof) is treated as **Gate 0**. This task's Phase 1 is shell + route tree + Home + Settings. | The task explicitly redefines the phase. The handoff phase plan still governs later work. |
| P1-02 | Phase 1 launches directly into `RootShell` (S04 Home). S01–S03 and S37–S39 are route stubs. | Onboarding, boot recovery and profiles are later-phase work. No fake boot state is invented. |
| P1-03 | The full route tree is represented by one catalogue covering S01–S65 + S44A. Later-phase screens open a stub that shows the screen ID, its proven outgoing edges and its owned dialogs. | Keeps every `03_NAVIGATION_MAP.md` edge navigable without pretending the feature exists. |
| P1-04 | Deep links are not registered or handled in Phase 1. | They belong to startup/auth/native work; no route silently accepts an unvalidated URI. |

## Home

| ID | Decision | Register |
|---|---|---|
| P1-05 | Ship five proven Home rows: Continue Watching, Trending, Popular, Recently released, Top rated. Other labels are hidden until U02 resolves. | U02 |
| P1-06 | All Home titles, descriptions, ratings and artwork are fictional local mock data. Poster art is a token-based gradient, not a network image. | Local-first rule |
| P1-07 | Hero auto-rotation uses the recovered 5 s phone interval. Pull-to-refresh re-runs the local repository. | `[CONFIRMED]` timer |
| P1-08 | Home loading/empty/error states are implemented with injectable repositories so tests can reach all three. Copy not present in the evidence is marked `[INFERRED]`. | U21 |
| P1-09 | D17 media info and D18 list status are local sheets. D18 changes an in-memory Phase 1 list only; no tracker or cloud write exists. | Tracker U15 |

## Settings and persistence

| ID | Decision | Register |
|---|---|---|
| P1-10 | One `SharedPreferences` store persists Phase 1 settings under pref-box-style prefixes (`theme_prefs.`, `nav_prefs.`, `home_rows_prefs.`, `poster_prefs.`, `playback_prefs.`, `reader_prefs.`, `download_prefs.`, `torrent_prefs.`, `zmode_prefs.`, `app_face_prefs.`, `tracker_prefs.`, `discord_prefs.`). Hive is deferred. | R-02 / task allows shared_preferences |
| P1-11 | Dock default is Home, Search, My List, Settings. The user may reorder and hide tabs, but Home and Settings cannot both be removed; the minimum is two tabs. | D-16, U21 |
| P1-12 | Poster style names are **Poster**, **Compact**, **Wide**; the evidence proves a segmented control but not the labels. Default is Poster. | U21 |
| P1-13 | Download defaults: `Download/MOVEXA`, keep-private on, 1 parallel download, 1 connection per download. The smallest neutral values avoid inventing concurrency. | U05, U09 |
| P1-14 | Reader defaults: manga vertical paged, fit width, dark; novel 16 sp, 1.5 line height, dark. | U06 |
| P1-15 | Player-control defaults: Play/pause, Seek, Speed, Subtitles, Audio, Quality, Episodes, Sleep timer. Player UI is later; only the preference is stored. | F12 |
| P1-16 | Torrent settings are inert because the native torrent service is absent. No toggle is shown. | `[CONFIRMED]` hide-if-missing rule |
| P1-17 | Streaming services show a “Not available in this build” gate because no TMDB key exists. No key is added to `AppConfig`. | U22 |
| P1-18 | Donate is route-only from the profile-home stub and renders a gated page. No external URL is bundled or opened. | U26 |
| P1-19 | App-face selection is stored, but the native launcher-alias switch is not wired. Selecting an icon confirms D05 and states that switching applies in a later phase. | U31 |
| P1-20 | Backup file creation/restore is deferred; the page shows the local empty state and the cloud gate. | U32 |
| P1-21 | Release signing info remains a read-only About page. No keystore, `key.properties` or signing action is created or read. | D-05, task rule |

## Services and assets

| ID | Decision | Register |
|---|---|---|
| P1-22 | The five Phase 0 constants stay exactly `REPLACE_ME`. Tracker, Discord, Supabase account/sync and TV pairing keep their existing full-screen gates. | D-04 |
| P1-23 | Bundled assets: the three supplied fonts, six Lucide PNGs, three app-face previews and four provider logos. Compiled shaders, icon masters, generated/store art and previews not used by the UI are not bundled. | `07_ASSETS/ASSET_INDEX.md` |
| P1-24 | Provider logos are used only to identify the provider. They are not recoloured or incorporated into the MOVEXA mark. | Third-party identity rule |
| P1-25 | No Firebase plugin, `google-services.json`, analytics, crash reporting, push or network client is added. | D-03 |
| P1-26 | Text scaling and 48 dp tap targets are verified; colours come from the token layer so contrast can be audited in one place. | Accessibility requirement |

## Implementation hardening

| ID | Decision | Register |
|---|---|---|
| P1-27 | Settings root is searchable and grouped into cards. Unconfigured services stay visible with status pills and their “Not configured” gates instead of being hidden; hiding them would make the gate unreachable. | Task gate rule |
| P1-28 | The dock is a custom 367 × 54.9 dp pill surface with a solid surface, divider and shadow. No backdrop blur is applied because the dock blur radius/tint is `[UNKNOWN]` (U21); the shape and active pill still follow the measured dock. | U21 |
| P1-29 | D05 uses the shared `AppDialog` shell. Its actions use `OverflowBar`, so long labels stack instead of overflowing on narrow screens. Confirming changes the in-app preview and shows a snackbar; the native alias switch and app restart remain deferred. | U31 |
| P1-30 | Settings editors enforce minimums: two dock tabs with at least one of Home or Settings, one visible Home row, and one visible player control. Invalid or over-restrictive stored lists are normalised on load, including font, reader ranges and download path. | U21 |
| P1-31 | Reader settings expose theme, fit, direction, novel font size/line height and tap zones. Preload and margin values are not exposed because the evidence does not provide defaults for them. | U06 |
| P1-32 | Locale selection is deferred. Phase 1 is English-only and bundles no translations or locale assets; the S41 screen card lists theme, accent, font and motion, not locale. | F22 |
| P1-33 | Donate remains route-only from the future profile-home screen. Settings does not link to it because the proven S40 edge list has no S56 entry. | S40/S56 edges |
| P1-34 | The About page shows app, version, platform, data and phase facts plus a read-only release-signing page. No external site, repository, community or donation link is bundled. | D-05 |
| P1-35 | The debug APK pins NDK `28.2.13676358` because the transitive `jni` dependency of `shared_preferences_android` requires it. Flutter, Dart, Gradle, AGP and Kotlin stay at the required versions. | Build compatibility |
| P1-36 | Material You is not exposed in Phase 1. The theme is Dark or AMOLED, the default accent is coral `#FF4D57`, the font is the system default or a bundled font, and motion can be reduced. | U21 |
