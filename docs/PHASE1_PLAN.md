# Phase 1 plan — shell, navigation, Home and Settings

> Work copy: `D:\MOVEXA\app`, copied from the read-only handoff at
> `D:\MOVEXA\MOVEXA_HANDOFF\01_PROJECT`. This document is written before feature code.

## 0. Scope mapping and precedence

The handoff calls the toolchain proof “Phase 1” and the design-system/shell work “Phase 2”. This
task redefines Phase 1 as **app shell + full route tree + Home + Settings** and keeps the handoff’s
technical gate (build proof) as **Gate 0**. Where the two names disagree, this task definition wins;
the mapping is recorded here and in `PHASE1_DECISIONS.md`.

The scaffold is the baseline (`D-02`). It is extended, not replaced. All Phase 1 code is local-only:
no network client, no service call, no Firebase, no real credential.

## 1. In-scope screens and dialogs

### 1.1 Fully implemented

| ID | Screen | Required behaviour in Phase 1 | Spec tag |
|---|---|---|---|
| S04 | Home | Hero carousel (5 s auto-rotate), mode chips, quick actions, Continue Watching + four catalogue rows, pull-to-refresh, loading/empty/error states, media-info and list-status sheets | `[CONFIRMED]` shell; row catalogue `[UNKNOWN]` U02 |
| S40 | Settings | Searchable, grouped root page; every destination below; service status pills; “Not configured” gates | `[CONFIRMED]` |
| S41 | Appearance | Theme (Dark/AMOLED), 8 accent colours, font family, reduced-motion switch; live preview | `[CONFIRMED]` |
| S42 | App face | Classic/Default/Crescent icon previews, D05 confirmation, splash/banner note; native alias switch deferred (U31) | `[CONFIRMED]` screen, native handler `[UNKNOWN]` |
| S43 | Navigation bar | Dock tab order and visibility; minimum Home + Settings enforced (U21); live dock preview | `[CONFIRMED]` |
| S44 | Customise Home | Reorder/hide the five proven Home rows; persisted | `[CONFIRMED]`, catalogue U02 |
| S45 | Poster cards | Poster/Compact/Wide style, title and rating label switches; preview | `[CONFIRMED]` screen, style names `[INFERRED]` |
| S46 | Player controls editor | Enable and reorder player controls; persisted for the later player | `[CONFIRMED]` |
| S47 | Reader settings | Manga direction/fit/theme; novel font size, line height, theme; tap-zones entry | `[CONFIRMED]` |
| S48 | Tap zones | Left/centre/right action pickers; diagram preview | `[CONFIRMED]` |
| S49 | Download location | Location card (`Download/MOVEXA`), keep-private switch, parallel and connection steppers | `[CONFIRMED]`, layout U05 |
| S50 | Torrent settings | Inert page explaining the native torrent service is absent; no dead toggle | `[CONFIRMED]` rule: hide if service missing |
| S51 | Tracker settings | Full-screen AniList `ServiceGate`; configured body for AniList/MAL/Simkl/MangaBaka and D14 | `[CONFIRMED]` gate, OAuth U15 |
| S52 | Streaming services | “Not available in this build” gate (TMDB key absent) | `[CONFIRMED]` gate, U22 |
| S53 | Discord | Full-screen Discord `ServiceGate`; configured body with presence switch and D14 | `[CONFIRMED]` gate, U17 |
| S54 | Backup | Local empty state, local/cloud sections, Supabase inline gate; file actions deferred | `[CONFIRMED]` screen, local envelope U32 |
| S55 | Contributors | Static bundled credits, licence page, no remote fetch | `[CONFIRMED]` |
| S56 | Donate | Gated/inert page, route-only from the profile-home stub; no external URL | `[CONFIRMED]` gate, U26 |
| S57 | Pair a TV | Full-screen Supabase `ServiceGate`; signed-out/inert configured body | `[CONFIRMED]` gate, U16 |

### 1.2 Implemented as route-tree stubs (later-phase UI)

S05 Search, S06 My List, S07 Downloads, S08 History, S09 Schedule, S10 Genres, S11 See all,
S12 Person, S13 Lists hub, S14 Subscriptions, S15 Providers hub, S16 Sources, S17–S28 source
screens, S29 Detail, S30 Trailer, S31–S36 players/readers/downloads, S37–S39 profiles,
S44A Login, S58–S61 TV pairing/search, S62–S65 native surfaces, S01–S03 startup.

Each stub renders the screen ID, “Coming in a later phase”, its proven outgoing edges (tappable)
and its owned dialogs, so the complete map stays navigable.

### 1.3 Dialogs and overlays

| ID | Overlay | Phase 1 treatment |
|---|---|---|
| D01 | Shared alert shell | Implemented once and reused for confirmations |
| D05 | “Use the Classic icon?” | Implemented in S42; confirms the stored preference and states that native switching is later (U31) |
| D14 | Sign out of tracker / Discord | Implemented inside the configured S51/S53 bodies |
| D17 | Media info sheet | Implemented on Home (genres, status, technical rows) |
| D18 | List status sheet | Implemented on Home; local mock list only |
| D02–D04, D06–D13, D15–D16, D19–D30 | Other overlays | Not built; owned by later-phase screens, listed on their stubs. D16 remains a snackbar, not a dialog |

## 2. Route tree

- One `AppRoute` enum covers S01–S65 plus S44A.
- One static catalogue holds the screen ID, title, implementation state, outgoing screen edges and
  owned dialog IDs, transcribed from `03_NAVIGATION_MAP.md` §2–§3.
- `AppNavigator.pushRoute` maps implemented routes to real widgets and all others to
  `RouteStubScreen`. Stubs keep the whole tree navigable without pretending features exist.
- `RootShell` owns the four default dock tabs Home, Search, My List, Settings. Search and My List are
  stubs in Phase 1. Dock order/visibility is read from settings and updates live.
- Startup bypasses S01–S03/S37 in Phase 1 and launches the shell directly; onboarding/profile gates
  are stubs and are recorded as an assumption.

## 3. Files to create

```
lib/core/navigation/app_route.dart          route enum, catalogue, edges, dialogs
lib/core/navigation/app_navigator.dart      implemented-route switch + stub fallback
lib/core/navigation/root_shell.dart         custom four-tab dock
lib/core/navigation/route_stub_screen.dart  later-phase screen with live edge buttons
lib/core/settings/app_settings.dart         settings model, SharedPreferences controller, scope
lib/core/theme/app_theme.dart               colour/space/radius/type/motion tokens + ThemeData
lib/core/ui/app_dialog.dart                 D01 shared alert
lib/core/ui/app_sheet.dart                  shared bottom-sheet shell
lib/core/ui/state_views.dart                loading/empty/error views + skeleton
lib/core/ui/poster_card.dart                shared poster card
lib/core/ui/settings_widgets.dart           cards, tiles, switches, choices, segmented control
lib/features/home/home_screen.dart          S04
lib/features/home/models/home_models.dart   content mode, title, row, feed
lib/features/home/data/mock_home_repository.dart  local mock data, clearly separated
lib/features/home/widgets/...               hero, quick actions, content row, sheets
lib/features/settings/settings_screen.dart  S40
lib/features/settings/*_screen.dart         S41–S57 destinations
test/...                                    route tree, shell, Home, Settings, gates, assets, a11y
assets/fonts/Inter.ttf, Nunito-Regular.ttf, NotoSans-Regular.ttf
assets/icons/house.png, search.png, bookmark.png, settings.png, calendar-days.png, download.png
assets/icons/app_faces/preview_classic.png, preview_default.png, preview_crescent.png
assets/providers/anilist.png, mal.png, simkl.png, tmdb.png
```

## 4. Design and data rules

- One token layer: no widget declares a raw `Color(0x…)`, `Colors.*` or magic radius/space value.
  Default accent is coral `#FF4D57`; violet is a user choice. Native player accent is not used.
- 28 dp phone page inset, 4 dp spacing grid, 14 dp cards, pill chips/dock.
- All data is fictional and local. `MockHomeRepository` is the only source; it supports success,
  empty and failure for tests and has no HTTP import.
- Settings persist in one `SharedPreferences` instance under pref-box-style prefixes
  (`theme_prefs.`, `nav_prefs.`, `home_rows_prefs.`, `playback_prefs.`, `reader_prefs.`,
  `download_prefs.`, `torrent_prefs.`, `zmode_prefs.`).
- Service rows keep the Phase 0 `ServiceGate` behaviour. No new key is added to `AppConfig`; all
  five values stay `REPLACE_ME`.
- Assets are declared in `pubspec.yaml`; Flutter fails the build if a declared file is missing.
  Compiled shaders and master/store art are not bundled.

## 5. Out of scope (do not build in Phase 1)

- Onboarding, boot recovery, profiles, PIN/biometric lock.
- Search, My List, Schedule, Genres, Detail, players, readers, downloads, history, source
  ecosystems, source install/health/priority, subscriptions, TV pairing protocol, cloud sync,
  tracker OAuth, Discord RPC, Cast, Firebase, deep links, native player/settings activities.
- Real backup/restore files, real launcher-alias switching, real download folder picking.
- Any network request, API key, Firebase file, keystore, `key.properties` or release signing work.
- Phase 2 design-system expansion beyond the tokens needed by Phase 1 screens.

## 6. Gate 0 and verification

1. Gate 0 on the untouched scaffold: `flutter pub get`, `flutter analyze`, `flutter test`,
   `flutter build apk --debug`; every fix logged in `docs/GATE0_FIXES.md`.
2. Commit `gate0: scaffold builds`.
3. Implement shell + route tree; commit.
4. Implement Home; commit.
5. Implement Settings and destinations; commit.
6. Verify: analyze zero issues, all tests, debug APK path/size, secret/old-identity/keystore/network
   scans, report in `docs/PHASE1_REPORT.md`. Stop before Phase 2.

## 7. Open assumptions to record in `PHASE1_DECISIONS.md`

U02 (five proven Home rows), U05 (`Download/MOVEXA` tree), U09 (parallel/connection defaults),
U10/U13/U15/U16/U17/U22 (gated services), U21 (visual micro-spec, minimum dock tabs, poster style
names), U26 (no donate/community URLs), U31 (native icon channel), U32 (backup envelope deferred),
startup bypass, local mock catalogue, and the handoff-vs-task phase naming.
