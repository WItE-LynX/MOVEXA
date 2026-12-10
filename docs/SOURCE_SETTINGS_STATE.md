# Source settings — state

**Updated:** 7 December 2026 (repository/UI phase); current-state note 10 Dec 2026.
**Task:** implement the owner's source-management flow from
`D:\MOVEXA\Source settings screen shots`, with the reference hierarchy and the
MOVEXA design system.
**Base:** `230712a` (AniList connect follow-up).
**Position:** screens, state, routing and widget tests are done. Repository
metadata fetch was added after the owner asked to add a real CloudStream repo
(`phisher98/cloudstream-extensions-phisher`) and found the local preview
sources non-functional. `flutter analyze` is clean and the full suite passes.
Device verification of the real repo is in progress on `RZ8N824RNGF`. Batch B
is not started.

> **Current state (10 Dec 2026):** the “metadata only” policy below describes the
> 7 Dec repository-import phase and is historical. CloudStream `.cs3` and
> Mihon/Keiyoushi APK extensions are now downloaded and executed, Mihon manga
> sources resolve search/details/chapters, and the reader renders real pages.
> See `docs/SESSION_BACKUP_SOURCE_STREAMING.md` §10 and commit `7c7669e`.

## Scope

Routes now implemented:

| Route | Screen | Notes |
|---|---|---|
| S15 | Providers hub | Seven ecosystem rows, MOVEXA active, summary counts |
| S16 | Sources | Existing shell plus a top-right Source settings shortcut |
| S17 | Built-in sources | MOVEXA metadata providers (TMDB + AniList) |
| S18 | CloudStream sources | native `.cs3` host; playback and Downloads |
| S19 | Aniyomi sources | local manager |
| S20 | Mihon sources | native APK host; real search/details/reader |
| S21 | Mangayomi sources | kind chips, language filter, repo groups |
| S22 | LNReader sources | novel manager |
| S25 | Source settings | Providers, Source Priority, Streaming region, Source health, updates |
| S27 | Source priority | 3–20 try limit, reorderable sources, played counts |
| S28 | Source health | simulated test, healthy/dead/timed-out states, uninstall |

`Settings → Services & trackers → Sources` opens S25. The Sources tab header now
has a gear button with the same destination. The Stremio addon manager is reached
from the Stremio row in S15.

## Repository metadata policy (7 Dec 2026 — superseded for CloudStream/Mihon)

- The only pre-installed sources are the built-in MOVEXA metadata providers,
  TMDB and AniList. Every external ecosystem starts with zero repositories and
  zero sources.
- Adding a CloudStream-style repository fetches **metadata only**:
  `repo.json` → each `pluginLists` URL → the plugin array. Experiments with
  bare plugin arrays (Aniyomi/Mihon/Mangayomi shape) and Stremio manifests are
  parsed by the same loader. The parsed source names, languages, versions,
  type labels and icon URLs are stored in `SharedPreferences` under
  `sources.custom.*`, so the list survives a restart without another fetch.
- Extension binaries: the 7 Dec phase only stored catalogue records.
  CloudStream `.cs3` and Mihon/Keiyoushi APKs are now downloaded and executed
  by native hosts; LNReader JavaScript is still not executed.
- The Stremio Addons screen still creates local preview catalogues from the
  entered URL. It is the remaining preview-only surface and is documented as
  such on-screen.
- Source health is a local simulation. TMDB/AniList report seeded healthy
  results; other sources get a deterministic healthy/dead/timed-out status.
- Language filters, per-source preferences, priority order and the 3–20 try
  limit are stored as prefs under `sources.*` and rebuild through
  `AppSettingsController.notifyListeners`.
- Network access is no longer limited to repository/plugin-list URLs: the
  extension hosts also load source pages, images and playback streams.
  LNReader network behaviour is still not executed.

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
| `flutter test --no-pub` | **507 passed** |
| New tests | 10 in `test/source_settings_test.dart` (7 flow tests + fetch error + CloudStream parser + Stremio parser) |
| Network scan | repository URLs are user-supplied; no hard-coded provider/scraper endpoint |
| Profile APK | rebuilding after the metadata-fetch change; hash recorded below |
| Device install | IN PROGRESS — profile build installed on `RZ8N824RNGF` for the source pass |

The tests cover: Settings → S25 with region/update persistence, the Sources tab
shortcut, provider hub → add repo → install, priority slider and reorder,
simulated health test, Stremio add/remove, language/per-source preferences, a
fetch failure that stores nothing, and pure CloudStream/Stremio manifest
parsing.

## Pending device pass

Phone `RZ8N824RNGF` is connected. The installed profile build is being checked:

1. Settings → Sources: five rows, region sheet, both switches (done; the
   auto-update title was tightened after the 1.1× font-scale capture).
2. Providers: MOVEXA shows two enabled sources; external ecosystems start empty
   (done).
3. CloudStream → Add repo with
   `https://raw.githubusercontent.com/phisher98/cloudstream-extensions-phisher/refs/heads/builds/repo.json`:
   confirm the real 19-source list appears, install one, inspect Installed,
   language/type labels and source preferences.
4. Reject a bad URL and confirm the error dialog; confirm no repo is stored.
5. Source Priority and Source Health still reorder/test the installed set.
6. Sources tab: gear opens S25. Capture only under `/sdcard/MOVEXA_TEST/`,
   pull to `visual_ref/verify/`, then delete from the phone.
7. Push no commits; Batch B remains not started.

## Files

- `lib/features/sources/source_models.dart` — catalogue, built-ins, ecosystem config.
- `lib/features/sources/source_library.dart` — prefs-backed local state.
- `lib/features/sources/source_network.dart` — manifest fetch + CloudStream/generic/Stremio parsers.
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
