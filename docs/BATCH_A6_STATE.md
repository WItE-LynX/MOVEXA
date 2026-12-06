# Batch A6 — state

**Updated:** 6 December 2026
**Task:** Batch A6 — connect Movies & Series to the TMDB API (metadata and images only).
**Position:** M4 (CR-76 attribution and settings) complete and verified. STEP 3 (device, performance and release verification) is next.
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

## M3 record — CR-75 details, seasons and trailer

- `TitleDetailScreen` now loads TMDB details for `tmdb-movie-*` / `tmdb-tv-*` ids when the bundle was
  not supplied, passes the profile's Kids Mode flag, and enriches the sparse rail entry through
  `mapTmdbDetailsToMediaTitle`. Only values TMDB supplied replace list values; missing fields keep the
  fallback. The hero uses the `original` TMDB backdrop and re-resolves when the details payload brings
  the official trailer id. The footer reads exactly `Metadata provided by TMDB`.
- TV details show a real TMDB season selector. The first season loads automatically, including when
  the details bundle arrives after the Episodes tab was built. Each episode shows its still, number,
  name, air date, runtime, score and overview; missing fields stay hidden. A failed season load offers
  Retry and never invents episodes.
- Movies show exactly one `Play your own file` entry that opens the existing local media picker. There
  is no stream, resolver, scraper, provider list or direct-play repository.
- Cast comes from `credits.cast` with actor name plus `as character`; TMDB profile images use `w185`.
  A TMDB cast member without a character hides that line instead of showing a made-up role. TMDB titles
  show no audio/language selector because TMDB has no dub data; AniList cast behaviour is unchanged.
- Relations keep collection parts, recommendations and similar titles in separate groups; a collection
  part opens the normal title page. Details lists runtime or episode runtime, seasons/episodes, status,
  genres, networks, production companies, origin, original and spoken languages, certification, dates,
  score with vote count and popularity, omitting empty fields.
- Like, save sheet, notification settings and comments were not changed. The official embedded trailer
  player keeps the A5 autoplay/reduce-motion/Kids Mode/full-screen gates and now names TMDB when it has
  no official trailer.
- `docs/TMDB_MAPPING.md` section 6 records the details, season, cast, relations, local-file and footer
  behaviour. Decisions A6-D19–A6-D21 record details enrichment, late season loading and hero
  re-resolution.
- Verification: `flutter analyze` 0; 12 new M3 tests; full suite 461 passed; debug APK green.
  APK `build\app\outputs\flutter-apk\app-debug.apk`, 248,248,936 B, SHA-256
  `DBC49C8D3F331C0EA392B5D1371DE7CDDCE376533EBFB3DE60D16D3C49D7293C`.
- No token: no live TMDB request or token-backed device capture was made. SAMPLE fallback is unchanged;
  `env/dev.json` remains absent and ignored.

## M4 record — CR-76 attribution and settings

- About and Contributors show the exact notice `This product uses the TMDb API but is not endorsed or
  certified by TMDb.` About names TMDB for Movies & Series metadata and artwork and opens the existing
  open-source licence page; Contributors keeps its static licence rows and now carries the same
  notice. The supplied logo is an SVG and no SVG renderer is in the stack, so the logo remains
  NEEDS-FILE under A6-D09 and no substitute artwork was drawn.
- Privacy Centre now says TMDB for Movies & Series and SAMPLE when Online metadata is off. It adds a
  Metadata language picker backed by the existing ContentLanguageList and a Metadata region picker
  with the device region preselected. Online metadata, Load images, Clear metadata cache (live size),
  and Autoplay trailers remain in the same card.
- `metadata_prefs.language` defaults to Content language and `metadata_prefs.region` to the device
  ISO region (fallback `IN`). Both persist, reject invalid values, and reset with Reset all settings.
  `AppSettingsController` receives the device region from `main()`; `TmdbConfig.fromEnvironment`
  uses the stored values at startup.
- `TmdbClient` keeps a mutable language/region: every request sends them and every cache key includes
  them, so a Settings change takes effect without a rebuild and cannot reuse another locale's entry.
  `TmdbProvider.updateLocale` maps the Content-language name to a TMDB tag and
  `MetadataService.updateMetadataLocale` is the settings-to-provider seam.
- `docs/SETTINGS_AUDIT.md` records the new keys, defaults, readers and test evidence.
- Verification: `flutter analyze` 0; 11 new M4 tests in `batch_a6_m4_test.dart`; full suite 472 passed;
  debug APK green. APK `build\app\outputs\flutter-apk\app-debug.apk`, 248,248,936 B, SHA-256
  `30A5DE77520E8BCFAFD1468623B95B6089C240791A3BA1ABA2CC70E136164260`.
- No token: no live TMDB request or token-backed device capture was made. SAMPLE fallback is unchanged;
  `env/dev.json` remains absent and ignored.

## Next

1. STEP 3 device/performance/release verification, TRACE/REPORT/HANDOFF and final scans, then stop
   before Batch B. Live TMDB device checks and the token-backed release build remain NEEDS-FILE while
   `env/dev.json` is absent.
