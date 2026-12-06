# Batch A6 — state

**Updated:** 6 December 2026
**Task:** Batch A6 — connect Movies & Series to the TMDB API (metadata and images only).
**Position:** M2 (CR-74 rails, search, genres, filters) complete and verified. M3 (CR-75 details and seasons) is next.
**Starting commit:** `c41f541` (Batch A5 close-out), tag `batch-a6-start`.
**Spec commit:** `fb076fe` in the `D:\MOVEXA\SPEC_V2` repo.
**Stop rule:** if context runs low, finish the current milestone, commit, record the exact position
here and stop. Batch B is not started.

## Safety

| Item | Value |
|---|---|
| Source backup | `D:\MOVEXA_BACKUPS\app_source_batch_a6_20261206.zip` |
| Backup size | 146,196,480 B |
| Backup SHA-256 | `9E72DBF1A54895DA2E28BDDCDEC3BD3FD921933FEDA4F47F078D73C6223AAC62` |
| Backup exclusions | `build/`, `.dart_tool/`, `build_logs/`, `env/`, keystores and `key.properties` |
| Start tag | `batch-a6-start` on `c41f541` |
| Worktree at start | clean apart from the untracked local `env/` secret folder |
| Device | Samsung SM-A217F `RZ8N824RNGF` connected and authorised |

## TMDB credentials

`env/dev.json` is **absent**. The only file under `env/` has a nonstandard name and was listed but
never opened; it is now ignored and must not be read, copied or committed. The real token was not
available to this run, so:

- all TMDB request/response work is developed and tested with a fake HTTP client and hand-written
  fixtures;
- the app must fall back to the existing SAMPLE catalogue exactly as before;
- live-device TMDB checks and the token-backed release build are **NEEDS-FILE**;
- `env/dev.example.json` contains only a placeholder.

`git check-ignore` proves `env/dev.json` is ignored. The token, if supplied later, must live at
`env/dev.json` and is injected only through
`--dart-define-from-file=env/dev.json`.

## TMDB attribution assets

`D:\MOVEXA\user_assets\tmdb_logo\` contains one user-provided SVG
(`blue_square_2-d537fb228cf3ded904ef09b136fe3fec72548ebc1fea3fbbd1ad9e36364db38b.svg`,
2,577 B). Decision A6-D09: it is bundled unmodified only if the existing Flutter stack can render
it; otherwise the exact text notice ships and the logo is a NEEDS-FILE. No logo is drawn,
recoloured or recreated.

## STEP 1 record

- `SPEC_V2\12_CHANGE_REQUESTS.md` now records CR-73–CR-76 and their acceptance notes.
- `SPEC_V2\00_DECISIONS_LOCKED.md` has the Batch A6 addendum (D-TOK-73–D-TOK-82).
- `SPEC_V2\14_NETWORK_AND_METADATA.md` has the two TMDB hosts, rate/cache/Kids Mode rules and
  updated counts.
- `SPEC_V2\00_README.md` notes Batch A6 and the CR-01–CR-76 register.
- App docs: `BATCH_A6_PLAN.md` (M1–M4 + visual references), `BATCH_A6_DECISIONS.md` and
  `SECURITY_NOTES.md`.
- Counts unchanged: 91 spec files / 82 active screens / 9 archived / 19 new; question register 115;
  metadata providers 2 (TMDB active when configured, AniList retained but disabled).

## M1 record — CR-73 TMDB data layer

- Added `tmdb_config.dart`, `tmdb_models.dart`, `tmdb_client.dart`, `tmdb_mapping.dart` and
  `tmdb_provider.dart`; `TitleMetadataBundle` now carries optional typed `TmdbTitleDetails`.
- `TmdbClient` uses the single allowlisted HTTPS GET seam, Bearer auth, `include_adult=false`,
  language/region, a 20 req/s token bucket, 429 `Retry-After` + jitter backoff, in-flight dedupe,
  list/details/configuration TTLs and token redaction. Endpoints cover trending, movie/TV lists,
  discover, search, details with `append_to_response`, seasons, episodes, genres and configuration.
- `TmdbProvider` implements home (nine CR-57 rails), search, browse, details and genres for
  `ContentType.movieTv` only; other types keep their path. `MetadataService` gained `browse()` and
  now allows `movieTv` when the provider supports it.
- Mapping covers Movie/Series, origin, original language, region-first certification, zero-vote
  rating, runtime/episodes, status, genres, networks/companies, collection, official YouTube
  trailer and external ids. No DUB/SUB/language badge, audio filter or profile images.
- Kids Mode uses the conservative certification/genre gate and hides unknown certification.
- Cache: lists 12 h, details 24 h, configuration/genres 24 h, stale-while-revalidate, 64 MB cap,
  absolute 30-day purge. Offline serves fresh cache.
- Verification: `flutter analyze` 0; 21 A6 tests; full suite 426 passed; debug APK green.
  APK `build\app\outputs\flutter-apk\app-debug.apk`, 248,248,936 B, SHA-256
  `A955A9973AB54985B30D2FB50F3EC4B3D1078E5BB5F680077E01D1084FCF273E`.
- No token was available, so no live TMDB request or token-backed device check was made; the
  SAMPLE fallback is unchanged. `env/dev.json` remains absent and ignored.

## M2 record — CR-74 rails, search, genres, filters

- `main()` configures only `TmdbProvider` when the compile-time token is present; otherwise the SAMPLE
  catalogue is untouched. Home shows a debug-only `SAMPLE catalogue` pill while unconfigured.
- Home keeps the nine CR-57 rails and chip order. Every chip maps to a real TMDB query in
  `tmdb_queries.dart`; `docs/TMDB_MAPPING.md` records rail | chip | endpoint | parameters.
  Now Playing uses the documented `trending/all/day` proxy. Recommended For You uses the top three
  recognised genres saved in the local library, then falls back to `trending/all/week`.
- Rails use their natural endpoint only for `all` with no active filter; any chip/filter becomes
  `discover`. Sheet fields override conflicting chip fields, while the rail's Movie/Series type wins.
  Rail default sorts apply only while the sheet sort is still Popular. Upcoming TV starts tomorrow.
- Scoped search uses `search/multi`, minimum two characters, 400 ms debounce. Universal search
  merges TMDB with the other types by type without changing app-wide content selection. SAMPLE
  movie/TV hits are removed whenever TMDB is configured, so live and sample rows never mix.
- Genres uses only the TMDB movie+TV genre union when live, keeps the existing tile art, and opens
  See All in remote `discover` mode. Remote See All keeps the CR-59 two-pane layout, merges chip and
  sheet filters, dedupes pages and loads the next page at about 70% scroll using the existing helper.
- Filters V3 remote mode shows Sort, Year, Status, Minimum score, Format, Genres, Original language,
  Country and Length; Season and Audio language stay hidden. Apply/Reset/chips/persistence are
  unchanged. Kids Mode adds certification and Horror exclusions and preserves the Horror exclusion
  when the sheet excludes more genres.
- New decisions A6-D15–A6-D18 record filter precedence, natural-sort/search gating, the recommended
  fallback and the live genre union.
- Verification: `flutter analyze` 0; 23 new M2 tests; full suite 449 passed; debug APK green.
  APK `build\app\outputs\flutter-apk\app-debug.apk`, 248,248,936 B, SHA-256
  `2B5F51E54D8A7D72FDDE93EDBF03F69A9C3209BE68FE6D3DB06D70BD91AD6CF9`.
- No token: no live TMDB request or token-backed device check was made. SAMPLE fallback is unchanged;
  `env/dev.json` remains absent and ignored.

## Next

1. M3 CR-75 details: title backdrop/trailer, real seasons and episodes, movie local-file entry, cast,
   collection/relations, recommendations/similar, details and the “Metadata provided by TMDB” footer.
2. M4 CR-76 attribution/settings, then STEP 3 device/performance/release verification.
