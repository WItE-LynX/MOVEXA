# Source settings — state

**Updated:** 7 December 2026
**Task:** implement the owner's source-management flow from
`D:\MOVEXA\Source settings screen shots`, with the reference hierarchy and the
MOVEXA design system.
**Base:** `230712a` (AniList connect follow-up).
**Position:** screens, local state, routing and widget tests are done.
`flutter analyze` is clean and the full suite passes. Device capture is pending
because `RZ8N824RNGF` is disconnected. Batch B is not started.

## Scope

Routes now implemented:

| Route | Screen | Notes |
|---|---|---|
| S15 | Providers hub | Seven ecosystem rows, MOVEXA active, summary counts |
| S16 | Sources | Existing shell plus a top-right Source settings shortcut |
| S17 | Built-in sources | MOVEXA metadata providers (TMDB + AniList) |
| S18 | CloudStream sources | local manager |
| S19 | Aniyomi sources | local manager |
| S20 | Mihon sources | local manager |
| S21 | Mangayomi sources | kind chips, language filter, repo groups |
| S22 | LNReader sources | novel manager |
| S25 | Source settings | Providers, Source Priority, Streaming region, Source health, updates |
| S27 | Source priority | 3–20 try limit, reorderable sources, played counts |
| S28 | Source health | simulated test, healthy/dead/timed-out states, uninstall |

`Settings → Services & trackers → Sources` opens S25. The Sources tab header now
has a gear button with the same destination. The Stremio addon manager is reached
from the Stremio row in S15.

## Local-only policy

- The only pre-installed sources are the built-in MOVEXA metadata providers,
  TMDB and AniList. Every external ecosystem starts with zero repositories and
  zero sources.
- Adding a repository stores its URL/name/kind in `SharedPreferences` only.
  Nothing is fetched, parsed or executed. For testability the same local action
  creates three deterministic `Sample … Source` entries marked
  `Local preview · no remote code`; install, update, priority, language, health
  and uninstall operate on that local state.
- Stremio addon URLs use the same pattern: local record, local preview
  catalogues and Home rows, no manifest fetch.
- Source health is a local simulation. TMDB/AniList report seeded healthy
  results; other sources get a deterministic healthy/dead/timed-out status.
- Language filters, per-source preferences, priority order and the 3–20 try
  limit are stored as prefs under `sources.*` and rebuild through
  `AppSettingsController.notifyListeners`.
- No provider, scraper, extension, repository-fetch, resolver, remote-code or
  direct-play code was added. The network allowlist is unchanged.

## Reference parity decisions

- The reference brand “Zangetsu” is renamed to MOVEXA; the built-in screen title
  is “MOVEXA providers” and the FAB/action says “Add MOVEXA repo”.
- Accent, surfaces, cards, icon tiles, pills, sheets, dialogs and FAB placement
  use the MOVEXA tokens; Zangetsu's red accent is not copied.
- Screenshot sample repositories are not shipped as installed. The empty state
  is the first-run truth; user-added repositories appear immediately.
- Repositories tab keeps the screenshot's group card, source count, info menu
  (edit URL, remove) and repository menu. Installed tab keeps the search,
  chips, source rows and installed action.
- The Sources tab shell (S16) is intentionally unchanged apart from the settings
  shortcut requested by the owner.

## Verification

| Gate | Result |
|---|---|
| `flutter analyze --no-pub` | 0 issues |
| `flutter test --no-pub` | **504 passed** |
| New widget tests | 7 in `test/source_settings_test.dart` |
| Network scan | no host outside the existing allowlist |
| Profile APK | 188,745,213 B, SHA-256 `AEC574751A18B797FAC1B5AB328ED3A6BFC094DB3B83597BBA40B2DF1F529E36`; built 7 Dec 2026 14:49 with `--dart-define-from-file=env/dev.json` |
| Device install | PENDING — `adb devices` empty (`RZ8N824RNGF` disconnected) |

The seven new tests cover: Settings → S25 with region/update persistence, the
Sources tab shortcut, provider hub → add repo → install, priority slider and
reorder, simulated health test, Stremio add/remove, and language/per-source
preferences.

## Pending device pass

Phone `RZ8N824RNGF` was disconnected at implementation time. When it returns:

1. Install the profile APK (`adb install -r -d` if replacing the higher
   versionCode release). Do not read or print `env/dev.json`.
2. Settings → Sources: check the five rows, region sheet, both switches.
3. Providers: confirm MOVEXA shows two enabled sources and every external
   ecosystem is empty.
4. Mangayomi: add a repo, confirm the three preview sources, install one,
   switch to Installed, filter by language and open source preferences.
5. Source Priority: move a row, change the limit, relaunch and confirm the order.
6. Source Health: run the test, confirm statuses, uninstall a dead source.
7. Sources tab: confirm the gear opens S25; capture only under
   `/sdcard/MOVEXA_TEST/`, pull to `visual_ref/verify/`, then delete from the
   phone.
8. Push no commits; Batch B remains not started.

## Files

- `lib/features/sources/source_models.dart` — catalogue, built-ins, ecosystem config.
- `lib/features/sources/source_library.dart` — prefs-backed local state.
- `lib/features/sources/source_widgets.dart` — shared rows, chips, sheets, dialogs.
- `lib/features/sources/source_settings_screen.dart` — S25.
- `lib/features/sources/providers_hub_screen.dart` — S15.
- `lib/features/sources/ecosystem_sources_screen.dart` — S17–S22.
- `lib/features/sources/stremio_addons_screen.dart` — Stremio manager.
- `lib/features/sources/source_priority_screen.dart` — S27.
- `lib/features/sources/source_health_screen.dart` — S28.
- `lib/features/settings/settings_screen.dart` — Sources entry.
- `lib/features/sources/sources_screen.dart` — S16 shortcut.
- `lib/core/navigation/app_route.dart`, `lib/core/navigation/app_navigator.dart`.
- `test/source_settings_test.dart`, `test/route_catalog_test.dart`.
