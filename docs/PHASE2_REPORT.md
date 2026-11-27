# MOVEXA Phase 2 report

**Status:** complete. Phase 2 (design system V2 and shell) is delivered and verified.
**Date:** 27 November 2026.
**Work copy:** `D:\MOVEXA\app`
**Spec:** `D:\MOVEXA\SPEC_V2` (read-only except the three decision files).
**Kit handoff:** `D:\MOVEXA\MOVEXA_HANDOFF` (read-only; not modified).

---

## 1. Outcome

Phase 2 reworks the Phase 1 shell, Home and Settings to the merged V2 spec. It adds the real
S01 splash and S03 boot-error surfaces, the S37 local-profile shell, the fixed five-tab dock, the
Home top bar/drawer/Watch List, the six-group Settings root, the S41–S49 alignment, and the new
S85–S87 screens.

All data remains local mock data or local preferences. No network client, Firebase plugin, backend,
login, secret, keystore or `key.properties` was added. Token/Premium UI and the S74 surface remain
in Phase 6 as required.

Verification result:

| Check | Result |
|---|---|
| `flutter pub get` | exit 0 |
| `flutter analyze` | **No issues found** |
| `flutter test` | **44 passed, 0 failed** |
| `flutter build apk --debug` | **exit 0**, APK produced |
| Old-identity scan | no hits |
| Secret scan | no hits |
| Keystore / `key.properties` scan | none |
| Network / Firebase scan in `lib/` | no hits |
| Raw hex / font-size scan outside theme | none |
| Git remote | none |

The debug APK is:

- Path: `D:\MOVEXA\app\build\app\outputs\flutter-apk\app-debug.apk`
- Size: **185,083,669 bytes (176.51 MiB)**
- SHA-256: `72A6CA962DD1FC4690A4621F37F4CA1905D31646D7B766242B56F9A105775CC9`

The APK is a debug build and contains three ABIs (arm64-v8a, armeabi-v7a, x86_64), the Flutter
debug kernel, bundled fonts and the declared assets.

---

## 2. Toolchain

| Component | Version | Status |
|---|---|---|
| Flutter | 3.44.9 (stable) | unchanged |
| Dart | 3.12.2 | unchanged |
| Gradle wrapper | 8.14 | unchanged |
| Android Gradle Plugin | 8.11.1 | unchanged |
| Kotlin | 2.2.20 | unchanged |
| JDK | Temurin 17.0.21.1+2 | unchanged |
| compileSdk / targetSdk | 36 / 36 | unchanged |
| minSdk | 24 | unchanged |
| Android NDK | 28.2.13676358 | pinned, unchanged |

No Flutter, Dart, Gradle, AGP, Kotlin or NDK version was upgraded.

---

## 3. What was built

### 3.1 Theme and shared components

- One token source in `lib/core/theme/app_theme.dart`: colours, semantic type, spacing, radii,
  opacity, motion durations/curves, component sizes, elevation.
- `AppSizes` covers dock, settings card/row, search field, poster cards, profile tiles, drawer,
  splash loader, status icons and Home skeleton geometry.
- Eight kit accents; bundled Inter, Nunito and Noto Sans; no custom hex or remote font download.
- Dialog radius 14 dp and badge radius 8 dp are the nearest kit values; both are logged.
- No raw hex or raw font size remains outside `app_theme.dart`.
- Shared settings widgets expose fixed-row lists, scoped Reset, switches, choices and steppers.

### 3.2 Shell and startup

- **S01 Splash:** full-bleed `color.bg`, placeholder “M” symbol + MOVEXA wordmark, approved tagline
  `Your Gateway to Endless Fantasies`, 1600 ms hold, 1100 ms brand loader, reduced-motion static
  state, back disabled. Routes to S37 when no local profile is selected, otherwise to S04.
- **S03 Boot error:** one generic message, Try again, optional non-PII reference, no stack trace or
  internal detail.
- **S37 Profile picker:** one local profile “You” (Free, 1 of 1), Kids Mode tile, Manage profiles,
  Locked profile and Add profile gates. Selecting “You” enters the shell; the Profile dock tab
  hosts the same screen.
- **Fixed five-tab dock:** Home, Search, My List, Profile, Settings. The dock keeps the kit
  `367 × 54.9 dp` pill geometry, 24 dp icons and a 72 × 38 dp active pill. Hide/reorder is removed.
- **Profile tab:** opens the S37 local-profile shell; selecting the profile switches to Home.
- **Chat:** the top-bar action opens the S72 stub. Shared watchlists, account deletion and export
  remain absent.

### 3.3 Home (S04)

- Solid `surface` top bar at 56 dp with a symbol-only logo and Search, Notifications and Chat
  actions; hides on scroll down and returns on scroll up. Chat keeps the required red unread dot.
- Left drawer, width 356.6 dp, 320 ms `easeOutCubic`, opened from the logo or a left-edge swipe.
- Six sections: Anime, Movies & Series, Manga, Novels, Songs, Visuals. The first four switch the
  local mock mode; Songs and Visuals show “Coming in a later phase”.
- Fixed Home Watch List directly below the hero, with progress and See All opening the S08 stub.
- Quick actions: Genres, Schedule and lists, Downloads, Streaming.
- Five recommendation rows in the fixed default order: Continue Watching, Trending Now, Popular
  This Week, Recently Released, Top Rated.
- Mode chips are removed. Loading, empty, error/retry and pull-to-refresh states remain.
- Companion is stored ON but not drawn until Q-06 supplies a size/anchor; decorative artwork is
  stored OFF.

### 3.4 Settings (S40–S49)

- Six groups: Account & profile; Appearance & navigation; Playback & downloads; Notifications &
  privacy; Sources & trackers; About, legal & import/export.
- Search filters grouped rows; every change saves immediately; each state-owning page has a scoped
  Reset with feedback. The root has no global reset.
- No token row, balance or Premium state is shown.
- S41 Appearance: System/Dark/AMOLED, eight accents, bundled fonts, reduced motion, companion and
  artwork shortcuts, English-only note, reset.
- S42 App face: three bundled icon previews, splash and banner previews, confirmation, reset.
  Native launcher switching is not wired.
- S43 Navigation bar: fixed five-tab preview, no hide/reorder, solid surface style, no reset.
- S44 Customise Home: fixed hero and Watch List; five rows reorder and hide; reset.
- S45 Poster cards: poster/compact/wide, title and rating switches, live preview. No reset because
  the screen owns no reset in the spec.
- S46 Player controls: play/pause, seek and back are fixed; subtitles and audio are optional;
  quality, speed and sleep timer live in overflow; Cast is absent; reset.
- S47 Reader settings: manga and novel defaults with preview and reset.
- S48 Tap zones: previous page, next page and toggle controls only; conflict warning; reset.
- S49 Download location: `Download/MOVEXA` default, profile ownership note, privacy toggle,
  free-space “Not queried” gate, reset.

### 3.5 New settings screens

- **S85 Companion and artwork:** independent toggles, labelled placeholder previews, reduced-motion
  note, scoped reset.
- **S86 Accessibility:** reduced motion, platform text-scale preview, high-contrast note,
  screen-reader status, captions link, scoped reset.
- **S87 Notification settings:** nine local categories, optional categories OFF by default,
  Account & security locked ON, permission “Not configured” gate, per-series alerts gate, no quiet
  hours, scoped reset.

---

## 4. Tests

| Test file | Tests | Covers |
|---|---:|---|
| `test/app_config_test.dart` | 3 | placeholder credentials, placeholder detection, key names only |
| `test/startup_test.dart` | 3 | splash lockup/loader, generic boot failure, non-PII reference |
| `test/profile_picker_test.dart` | 2 | S37 selection into the shell, informational gates |
| `test/navigation_test.dart` | 2 | splash → S37 → five-tab shell, fixed tabs and Profile tab |
| `test/route_catalog_test.dart` | 6 | 73-route catalog, unique IDs, edges, five dock tabs |
| `test/home_screen_test.dart` | 9 | top bar, drawer, Watch List/See All, hero sheets, loading/empty/error, row settings |
| `test/settings_controller_test.dart` | 10 | defaults, theme, profile, row/player minimums, notifications, companion, clamps, persistence |
| `test/settings_screen_test.dart` | 8 | search, appearance, app face, every destination, gates, fixed dock, player, S85–S87 |
| `test/service_gate_test.dart` | 1 | service gate hides children while credentials are placeholders |
| **Total** | **44** | |

All tests pass. Home and Settings tests dispose the widget tree so no pending-timer failures remain.

---

## 5. Scans

The scans covered Dart, Kotlin, Java, XML, Gradle, YAML, properties and Markdown files outside
`build/`, `.dart_tool/`, `.git/`, `.gradle/` and `.kotlin/`.

| Scan | Pattern / target | Result |
|---|---|---|
| Old identity | `zangetsu`, `spyou`, `watch_app`, `katana` | no hits |
| Old identity assets | matching asset filenames | none |
| Secrets | Google API keys, `sk-`, GitHub/Slack tokens, private keys, `client_secret` values | no hits |
| Keystore | `*.jks`, `*.keystore`, `*.p12`, `key.properties` | none; `android/key.properties` absent |
| Network | `http://`, `https://`, `HttpClient`, `package:http/`, `dio`, `WebSocket`, `Socket(` in `lib/` | no hits |
| Firebase | `Firebase`, `google-services`, `google-services.json`, `firebase_options.dart`, `GoogleService-Info.plist` | none |
| Theme | raw `0x` colours and raw `fontSize` outside `app_theme.dart` | none |
| Git remote | `git remote -v` | none |

`C:\MOVEXA_KEYS` was not accessed. No keystore or `key.properties` was created or modified.

---

## 6. Decisions and spec changes

- Step 0 recorded Q-92–Q-100 as D-TOK-22–D-TOK-30 in `SPEC_V2/00_DECISIONS_LOCKED.md`, closed them
  in `06_OPEN_QUESTIONS.md`, and locked C-12/C-35 in `05_CONFLICTS.md`. Q-95 keeps the modified rule:
  when the daily cap is already reached, warn before play, award nothing and do not consume the
  30-day lock.
- The open-question summary is **87 open**, with the nine token questions closed.
- Phase 2 implementation decisions P2-D01–P2-D30 are recorded in `docs/PHASE2_DECISIONS.md`.
- No other spec file was edited.

Notable overrides recorded in the decision log:

- **P2-D09:** all five dock tabs are fixed; S43 hide/reorder is not implemented.
- **P2-D10:** the player control set is fixed; Cast is absent; reorder handles wait for a real
  player.
- **P2-D17:** no token balance, Premium state, S74 or Settings token row in Phase 2.
- **P2-D18:** S37 has one local profile; Kids Mode, PIN, Manage profiles and Add profile are gates.
- **P2-D19:** the drawer lists six sections; Songs and Visuals are later-phase notices.
- **P2-D27:** scoped resets exist on S41, S42, S44, S46, S47, S48, S49, S85, S86 and S87; S43 has
  no owned state and no reset; the Settings root has no global reset.

---

## 7. Deferred by design

- Token balance, ledger, Premium entitlement, S74 and the Settings token row (Phase 6/7).
- Full S38/S39 profile management, S77 account, S80 Privacy Centre and S84 import/export.
- Songs and Visuals catalogues (Phase 4).
- Chat, shared watchlists, account deletion and account export.
- Player, readers, downloads, sources, trackers, TV, Cast and notification delivery.
- Native icon-channel switching, final brand art, companion art and decorative artwork.
- Real backend, Google OAuth and release fingerprint (Phase 7).

---

## 8. Commits

Phase 2 is committed in the app git on `master` with no remote:

- `e514189` — phase2: theme tokens and shared component geometry
- `d41e47a` — phase2: splash, fixed shell, home and settings rework
- `8450e2d` — phase2: keep the S37 add-profile gate reachable
- The report commit follows this file.

Phase 1 remains at `9a05409`.
