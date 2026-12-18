# MOVEXA Phase 1 report

**Status:** complete. Phase 1 is delivered and verified; Phase 2 has not been started.
**Date:** 27 November 2026.
**Work copy:** `D:\MOVEXA\app`
**Handoff:** `D:\MOVEXA\MOVEXA_HANDOFF` (read-only; not modified)

---

## 1. Outcome

Phase 1 delivers the MOVEXA app shell, the complete S01-S65 + S44A route tree, the Home screen
(S04) and Settings (S40) with its S41-S57 destinations. All data is local mock data or local
preferences. No network client, Firebase plugin, secret, keystore or real service credential is
present.

Verification result:

| Check | Result |
|---|---|
| `flutter analyze` | **No issues found** |
| `flutter test` | **34 passed, 0 failed** |
| `flutter build apk --debug` | **exit 0**, APK produced |
| Secret scan | none |
| Old-identity scan | none |
| Keystore / `key.properties` scan | none |
| Network-reference scan | none |
| Firebase / `google-services.json` scan | none |
| Git remote | none |

The debug APK is:

- Path: `D:\MOVEXA\app\build\app\outputs\flutter-apk\app-debug.apk`
- Size: **185,083,669 bytes (176.51 MiB)**
- SHA-256: `2D0F1CB42FDC735FA30D3063D12D364D388243D1DA19005E00D8E8F75318CF76`

The APK is a debug build and contains three ABIs (arm64-v8a, armeabi-v7a, x86_64), the Flutter
debug kernel, bundled fonts and the declared assets. Its size is expected for a debug build.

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
| Android NDK | 28.2.13676358 | pinned for plugin compatibility |

The NDK pin was added because `shared_preferences_android` pulls in the `jni` package, which asks
for NDK 28.2.13676358. The installed NDK 28.2 is backward compatible with the rest of the project.
No Flutter, Dart, Gradle, AGP or Kotlin version was upgraded.

---

## 3. Verification detail

### 3.1 Commands

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

All four commands exited 0. The final analyze run reported `No issues found!`; the final test run
reported `All tests passed!` with 34 tests.

### 3.2 Test breakdown

| Test file | Tests | Covers |
|---|---:|---|
| `test/app_config_test.dart` | 3 | all service constants remain `REPLACE_ME`; placeholder detection; key names only |
| `test/route_catalog_test.dart` | 6 | 66-route coverage, unique S IDs, valid edges, dock defaults, implemented routes, Settings links |
| `test/navigation_test.dart` | 2 | four default dock tabs, hidden-tab recovery |
| `test/home_screen_test.dart` | 8 | hero/rows, mode switching, D17, D18, loading, empty, error/retry, hidden rows and poster labels |
| `test/settings_controller_test.dart` | 8 | defaults, dock rules, ordering, home-row/player minimums, clamps, persistence, invalid stored values |
| `test/settings_screen_test.dart` | 6 | search, appearance persistence, D05 app face, every destination renders, gates, editor rejection |
| `test/service_gate_test.dart` | 1 | service gate hides children while credentials are placeholders |
| **Total** | **34** | |

Home and Settings tests dispose the widget tree after the 5 s hero timer, so no pending-timer
failures remain.

### 3.3 Scans

The scans covered Dart, Kotlin, Java, XML, Gradle, YAML, properties and Markdown files outside
`build/`, `.dart_tool/` and `.git/`.

| Scan | Pattern / target | Result |
|---|---|---|
| Old identity | handoff glossary pattern set (not reproduced here) | no hits |
| Secrets | Google API keys, `sk-`, GitHub/ Slack tokens, private keys, `client_secret` values | no hits |
| Keystore | `*.jks`, `*.keystore`, `*.p12`, `key.properties` (excluding the example) | none |
| Network | `http://`, `https://`, `HttpClient`, `package:http`, `dio`, `WebSocket`, `Socket(`, `Firebase`, `google-services` in `lib/` | no hits |
| Firebase | `google-services.json`, `firebase_options.dart`, `GoogleService-Info.plist` | none |
| Git remote | `git remote -v` | none |

`android/app/build.gradle` still contains the Phase 0 release-signing wiring that reads
`key.properties` when the file exists. No such file exists and none was created. Release builds
continue to fall back to debug signing, as documented in Phase 0.

`.gitignore` covers `.dart_tool/`, `build/`, `android/.gradle/`, `android/.kotlin/`,
`android/local.properties`, `android/key.properties`, `*.jks`, `*.keystore` and `*.p12`.

---

## 4. What was built

### 4.1 App shell and route tree

- `RootShell` (S04) hosts the four default dock tabs: Home, Search, My List and Settings.
- The dock is the custom MOVEXA pill surface (367 × 54.9 dp, pill radius, 72 × 38 dp active pill),
  not a Material `NavigationBar`. It is height-bounded so it cannot consume the body area.
- Tabs are kept alive in an `IndexedStack`; hidden tabs are removed from the dock and the shell
  recovers to a visible tab.
- `AppRoute` is a single enum covering **66 entries**: S01-S65 plus S44A. `AppRouteInfo` records
  each screen ID, title, outgoing edges, owned dialogs and Phase 1 implementation state.
- `AppNavigator` pushes catalogued routes. Later-phase routes open `RouteStubScreen`, which shows
  the screen ID, title, “Coming in a later phase”, and the proven outgoing edges and dialogs.
- Deep links are deliberately not registered in Phase 1.

### 4.2 Home (S04)

- Local `MockHomeRepository` with success, empty and failure scenarios; no HTTP client.
- Fictional local catalogue for Anime, Movie & TV, Manga and Novel modes.
- Hero carousel with the recovered 5 s rotation, page indicator, Details, Info (D17) and My List
  (D18) actions.
- Quick actions for Genres, Schedule & lists, Downloads and Streaming.
- Streaming-services banner that opens the gated S52 page.
- Five Home rows: Continue Watching, Trending Now, Popular This Week, Recently Released, Top Rated.
- Row order and visibility follow `home_rows_prefs`; poster style and labels follow
  `poster_prefs`.
- Loading skeletons, empty state and error state with retry; pull-to-refresh re-runs the local
  repository.
- D17 media info and D18 list-status sheets are local only. The list status is in-memory for
  Phase 1; no tracker or cloud write exists.
- `reduceMotion` stops the hero rotation.

### 4.3 Settings (S40-S57)

| Screen | Delivered controls |
|---|---|
| S40 Settings | Searchable grouped destinations; About; service status pills; every Phase 1 destination |
| S41 Appearance | Dark / AMOLED, coral default accent plus accent choices, system or bundled font, reduce motion, live preview |
| S42 App face | Three bundled icon previews, D05 confirmation, stored selection, native alias switch deferred |
| S43 Navigation bar | Live dock preview, reorder, show/hide, reset; minimum two tabs and at least one of Home/Settings |
| S44 Customise Home | Row reorder, show/hide, reset; at least one row stays visible |
| S45 Poster cards | Poster / Compact / Wide, title and rating label switches, live preview |
| S46 Player controls | Reorder, show/hide, reset; at least one control stays visible |
| S47 Reader settings | Manga direction/fit/theme; novel font size, line height and theme; live novel preview; tap-zone link |
| S48 Tap zones | Left, centre and right actions, persisted under `zmode_prefs` |
| S49 Download location | Folder presets, default `Download/MOVEXA`, keep-private, parallel downloads, connections per download |
| S50 Torrent settings | Inert page; native engine absent, no toggle starts a job |
| S51 Tracker settings | AniList / MAL / Simkl / MangaBaka rows; OAuth and sync controls disabled behind the existing gate |
| S52 Streaming services | “Not available in this build”; region and provider rows gated on the missing TMDB key |
| S53 Discord | Rich Presence gate on the missing Discord application; no SDK initialisation |
| S54 Backup & Restore | Local empty state and cloud gate; file creation/restore deferred |
| S55 Contributors | Static credits plus bundled Lucide, font and MPL licence notices |
| S56 Donate | Gated page; route-only from the future profile home, not linked from S40 because the proven S40 edge list has no S56 edge |
| S57 Pair a TV | Pairing gate on the missing Supabase configuration; no QR or relay request |

The S40 root also links the later-phase destinations S07 Downloads, S08 History, S15 Providers hub,
S16 Sources, S27 Source priority and S28 Source health. Those open the route stub, so no row is a
dead end.

The About page shows app, version, platform, data and phase facts. Release signing is a read-only
page. No external site, repository, community or donation URL is bundled.

### 4.4 Persistence

One `SharedPreferences` store holds every Phase 1 preference under the recovered pref-box-style
prefixes:

`theme_prefs.`, `nav_prefs.`, `home_rows_prefs.`, `poster_prefs.`, `playback_prefs.`,
`reader_prefs.`, `download_prefs.`, `torrent_prefs.`, `zmode_prefs.`, `app_face_prefs.`,
`tracker_prefs.`, `discord_prefs.`

Defaults are recorded in `docs/PHASE1_DECISIONS.md` (P1-10 to P1-21 and P1-27 to P1-36). Invalid
or over-restrictive stored values are normalised on load: unknown enum names fall back, dock lists
keep four unique tabs with a safe visible set, Home rows keep at least one visible, player controls
keep at least one visible, novel font/line-height values are clamped, and an empty download path
returns to `Download/MOVEXA`.

### 4.5 Accessibility and layout hardening

- Interactive targets use at least 48 dp where the design allows it.
- The dock, accent swatches and app-face cards expose semantic labels and selected state.
- Colours come from the token layer (`AppColors`, `AppAccents`, `AppPalette`) so contrast can be
  audited centrally.
- Long dialog actions use `OverflowBar`; long labels and card text use `Flexible`/ellipsis.
- Home and Settings scrollables have stable keys for tests and screen-reader traversal.
- The dock is height-bounded; this fixed a real Phase 1 bug where an unconstrained `Center` made
  the dock fill the screen and collapsed the Settings body.

---

## 5. Gates and deferred work

The five Phase 0 service constants remain exactly `REPLACE_ME`:

- `SUPABASE_URL`, `SUPABASE_ANON_KEY`
- `DISCORD_CLIENT_ID`
- `ANILIST_CLIENT_ID`, `ANILIST_REDIRECT_URL`

Every service-backed surface shows its existing “Not configured” gate and does not call out.
Deferred items are recorded in `docs/PHASE1_DECISIONS.md`:

- Native launcher-alias switching for S42/D05.
- Backup file creation/restore and cloud backup.
- Torrent engine and its settings.
- Tracker OAuth, Discord SDK, TV pairing/relay, streaming-provider data.
- Locale selection and remote fonts.
- Deep links and the S01-S03/S37-S39 startup/profile flow.
- Reader preload and margin values, whose defaults are not in the evidence.

---

## 6. Build notes

- Gate 0 is recorded in `docs/GATE0_FIXES.md`; it covers the toolchain proof, the Gradle cache
  repair and the NDK auto-install.
- The first Phase 1 build logged a Kotlin incremental-cache exception while closing its cache but
  still exited 0. The final build is clean after the NDK pin.
- The final incremental build took 7.8 s; the first clean Phase 1 build took 792.2 s.
- `android/app/build.gradle` now pins `ndkVersion "28.2.13676358"`. This is a build compatibility
  fix, not a toolchain upgrade.

---

## 7. Git history

| Commit | Message |
|---|---|
| `733eb9d` | `gate0: scaffold builds` |
| `5154177` | `phase1: app shell and route tree` |
| `878811e` | `phase1: home screen` |
| `1cbbf8b` | `phase1: settings` |
| `b7e2aeb` | `phase1: settings hardening` |
| final commit | `phase1: report and decisions` (this documentation) |

The repository has no remote. The local identity is `MOVEXA Phase 1 <phase1@movexa.local>`.

---

## 8. Assumptions

Every `[UNKNOWN]` or implementation judgement is recorded in `docs/PHASE1_DECISIONS.md`. The key
assumptions are:

- The handoff’s “Phase 1” toolchain proof is Gate 0; this task’s Phase 1 is shell + Home + Settings.
- Phase 1 launches directly into `RootShell`; S01-S03 and S37-S39 are stubs.
- Home uses five proven row labels and fictional local data; other labels wait for U02.
- Poster styles are Poster, Compact and Wide; default is Poster.
- The dock uses a solid pill surface rather than an invented blur radius/tint (U21).
- Settings minimums are two dock tabs, one Home row and one player control.
- Donate is route-only and not linked from S40, matching the proven edge list.
- Material You and locale selection are not exposed in Phase 1.

---

## 9. Stop point

Phase 1 is complete. No Phase 2 work has been started: no player, reader, source, tracker, account,
backup, torrent, TV or native-player implementation was added. The work copy is ready for the next
phase after review.

---

## Appendix: reproduce

```powershell
$env:PATH = 'C:\dev\flutter\bin;C:\Program Files\Git\cmd;' + $env:PATH
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot'
$env:ANDROID_HOME = 'C:\dev\Android\Sdk'
$env:ANDROID_SDK_ROOT = 'C:\dev\Android\Sdk'
cd 'D:\MOVEXA\app'

flutter pub get
flutter analyze
flutter test
flutter build apk --debug
Get-Item build\app\outputs\flutter-apk\app-debug.apk
Get-FileHash build\app\outputs\flutter-apk\app-debug.apk -Algorithm SHA256
```
