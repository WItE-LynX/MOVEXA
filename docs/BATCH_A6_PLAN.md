# Batch A6 — plan (TMDB metadata for Movies & Series)

**Date:** 6 December 2026
**Source:** Batch A6 brief (`D:\MOVEXA\prompts\BATCH_A6_ TMDB . md\batch a6.txt`).
**Starting commit:** `c41f541` (A5 close-out); tag `batch-a6-start`.
**Position:** STEP 0–3 complete. Live TMDB device checks and the token-backed release remain
NEEDS-FILE while `env/dev.json` is absent. Batch B is not started.
**Stop rule:** finish the current milestone, commit, write the exact position to
`docs/BATCH_A6_STATE.md` and stop. Batch B is never started.

## Scope and boundaries

- TMDB is a **metadata and image provider only** for Movies & Series. No streams, watch providers,
  analytics, user data or direct-play repository.
- Without `env/dev.json` the app keeps the existing SAMPLE catalogue and every screen behaves as it
  does today. Live TMDB device checks are NEEDS-FILE until the token is supplied.
- No visible provider, extension, repository, scraper, resolver, content-detector, source catalogue
  or direct-play feature. Trailers stay the official embedded player.
- MOVEXA stays free: no tokens, Premium, ads or payments. No keystore or `key.properties`;
  `C:\MOVEXA_KEYS` is untouched; the 143 companion packages stay byte-identical.

## Milestones

| Milestone | Scope | Change requests | Exit gate |
|---|---|---|---|
| STEP 0 | Safety snapshot, start tag, ignore proof, state file | — | Done at `a8ce989` |
| STEP 1 | CR register, decisions, network spec, security notes, this plan, visual references | CR-73–CR-76 | Spec committed; counts recomputed; no app code |
| M1 | TMDB typed client, models, mapping, provider, cache/rate/offline, fake-HTTP tests | CR-73 | `flutter analyze` 0; full tests green; debug APK green; commit `batch A6: M1 TMDB data layer` |
| M2 | Rails, chips, scoped/universal search, genres, Filters V3, Kids Mode, prefetch, mapping doc | CR-74 | `flutter analyze` 0; full tests green; debug APK green; commit `batch A6: M2 rails search genres filters` |
| M3 | Title page hero/trailer, seasons/episodes, local-file entry, cast, relations, details, footer | CR-75 | `flutter analyze` 0; full tests green; debug APK green; commit `batch A6: M3 details and seasons` |
| M4 | About/Credits logo and notice, privacy/metadata settings, cache controls, settings audit | CR-76 | `flutter analyze` 0; full tests green; debug APK green; commit `batch A6: M4 attribution and settings` |
| STEP 3 | Device checks, profile performance/PSS, split release APKs, TRACE/REPORT/HANDOFF, final scans | CR-73–CR-76 | Evidence recorded; APK sizes and SHA-256 exact; Batch B untouched |

Each milestone also updates `docs/BATCH_A6_STATE.md` and `docs/BATCH_A6_DECISIONS.md` before the
commit.

## Planned source layout

| File | Purpose |
|---|---|
| `lib/core/network/network_allowlist.dart` | Add exactly `api.themoviedb.org` and `image.tmdb.org`; helper predicates and image URL builder |
| `lib/features/metadata/data/tmdb_config.dart` | Compile-time token presence, language/region mapping, image sizes, limits |
| `lib/features/metadata/data/tmdb_client.dart` | Typed GET client, Bearer header, query builder, 429 backoff, dedupe, token redaction |
| `lib/features/metadata/data/tmdb_models.dart` | Typed movie/TV/detail/season/episode/credit/video/image/genre models |
| `lib/features/metadata/data/tmdb_mapping.dart` | TMDB → `MediaTitle`, bundle, cast, relations, certification and status mapping |
| `lib/features/metadata/data/tmdb_provider.dart` | `MetadataProvider` implementation for Movies & Series |
| `lib/features/metadata/data/metadata_service.dart` | Allow `movieTv`, add paginated `browse`, keep null when unconfigured |
| `docs/TMDB_MAPPING.md` | Rail \| chip \| endpoint \| parameters table, written in M2 |
| `test/.../tmdb_fixtures.dart` and `test/.../tmdb_*_test.dart` | Hand-written fixtures; no network |

## M1 checklist — CR-73 TMDB data layer

- [x] `TmdbConfig` reads `TMDB_READ_TOKEN` from the compile-time environment only; empty means
      unconfigured. Never log, print or expose the value.
- [x] `TmdbClient` talks only to `api.themoviedb.org` over HTTPS through the existing network layer,
      sends `Authorization: Bearer`, `accept: application/json`, `language`, `region`,
      `include_adult=false` and a 15 s timeout.
- [x] Typed endpoints: trending all/movie/tv; movie popular/top rated/now playing/upcoming; TV
      popular/top rated/on the air/airing today; discover movie/TV; search/multi filtered to
      movie/tv; movie/TV details with `append_to_response` (credits, videos, images,
      recommendations, similar, external_ids, content_ratings, release_dates); TV season and
      episode; genre lists; configuration.
- [x] Client token bucket defaults to 20 requests/second, configurable in one constant; HTTP 429
      honours `Retry-After` and backs off exponentially with jitter; identical in-flight requests
      dedupe.
- [x] `TmdbProvider` implements `MetadataProvider` for `ContentType.movieTv`: home, search, browse,
      details and genres. Other types keep their current path. `supportsMoviesAndSeries` is true.
- [x] Mapping: Movie/Series; origin from `origin_country`; original language; certification from
      release dates (movie) / content ratings (TV) with user region first; rating = `vote_average`
      (hidden when no votes); runtime/episode count; status; genres; networks; companies;
      collection; official YouTube trailer; external ids retained in the typed model.
- [x] No DUB/SUB/language badge, title suffix or audio filter for TMDB titles; original language
      only in Details.
- [x] Image URLs pick w185/w342/w500/w780 by display size and `original` only for the hero; image
      widgets use `cacheWidth`/`cacheHeight`; no profile/avatar images.
- [x] Cache: lists ≤ 12 h, details ≤ 24 h, configuration/genres ≤ 24 h; stale-while-revalidate;
      64 MB cap; absolute 30-day purge; offline serves cache or the shared Retry empty state.
- [x] Token-redaction test fails if the configured value appears in an exception, `toString()` or
      log path.
- [x] Fake-HTTP tests: mapping, allowlist, rate limiter, 429 backoff, TTL and purge, stale refresh,
      offline, adult exclusion, token never logged, malformed/empty payloads.
- [x] Gate: `flutter analyze` 0, full `flutter test` green, `flutter build apk --debug` green,
      commit `batch A6: M1 TMDB data layer`.

## M2 checklist — CR-74 rails, search, genres, filters

- [x] `main()` wires `TmdbProvider` only when the compile-time token is non-empty; without it,
      `MetadataService` stays unconfigured and every Movies & Series surface keeps SAMPLE.
- [x] SAMPLE remains the offline and no-token fallback and is labelled SAMPLE in debug builds only.
- [x] Home keeps the nine CR-57 rails and chips in the same order: Now Playing; Recently Released;
      Airing Now; Trending Now; Trending Movies; Trending TV Series; Top Rated; Upcoming;
      Recommended For You. Watch List/Continue stays first and outside the nine.
- [x] Every chip is backed by a real query; `docs/TMDB_MAPPING.md` records rail \| chip \| endpoint
      \| parameters. A chip real data cannot back is hidden, never faked.
- [x] Now Playing uses `trending/all/day` as the documented proxy; Recently Released/Airing Now use
      discover plus `now_playing`/`on_the_air`; Trending Movies/TV use the brief's language, country
      and genre mappings; Top Rated/Upcoming use top-rated/upcoming (TV upcoming by
      `first_air_date.gte` tomorrow); Recommended uses local library genres then trending.
- [x] Scoped search in Movies and Series uses `search/multi`, debounced about 400 ms, minimum 2
      characters, movies and TV only.
- [x] Universal search merges TMDB results with the other types, grouped by type, without changing
      the app-wide content selection.
- [x] Genres screen uses the TMDB genre lists and the existing per-type tile art.
- [x] Filters V3 for this type: Sort, Year, Status, Minimum score, Format, Genres, Original
      language, Country, Length. Season and Audio language hidden. Apply count, chips, Reset,
      persistence and two-pane See All keep working.
- [x] Kids Mode: G/PG/TV-Y/TV-Y7/TV-G/TV-PG and equivalents only; unknown certification hidden;
      Horror and similar genres and the adult flag excluded.
- [x] Lists work from cache offline; next page prefetched at ~70% scroll; upcoming rail images
      precached at display size.
- [x] Tests for every rail/chip mapping, both search modes, every filter, Kids Mode, empty/error/
      offline states, and the SAMPLE fallback.
- [x] Gate: `flutter analyze` 0, full tests green, debug APK green, commit
      `batch A6: M2 rails search genres filters`.

## M3 checklist — CR-75 details for Movies and Series

- [x] Hero uses the TMDB backdrop for 5 s, then the muted official trailer in the existing embedded
      player. Audio defaults off; full-screen landscape button; one instance; pause on scroll-out,
      leave and background; poster + play under reduce motion, Kids Mode off-limits, autoplay off or
      load failure; Autoplay Always / Wi-Fi only / Off respected.
- [x] Series Episodes use a real TMDB season selector; each episode shows still, number, name, air
      date, runtime and overview. Missing fields stay hidden, never invented.
- [x] Movies show one "Play your own file" entry that opens the local media picker; no streams,
      resolver, scraper or provider list.
- [x] Cast comes from credits with actor and character names; no fake language selector.
- [x] Relations show collection parts; recommendations and similar are separate groups.
- [x] Details show runtime, status, genres, networks, companies, origin countries, languages,
      certification, dates, score and vote count, hiding missing data.
- [x] Like, save sheet, notification settings and comments keep working unchanged.
- [x] Footer says "Metadata provided by TMDB".
- [x] Widget/unit tests for every section, empty/error/offline states and reduced-motion fallback;
      device captures when the token exists.
- [x] Gate: `flutter analyze` 0, full tests green, debug APK green, commit
      `batch A6: M3 details and seasons`.

## M4 checklist — CR-76 attribution and settings

- [x] About/Credits includes the approved TMDB logo unmodified from the owner's folder when the
      renderer supports it; otherwise the exact text notice only and NEEDS-FILE. No redraw or
      recolour.
- [x] Exact notice: "This product uses the TMDb API but is not endorsed or certified by TMDb."
- [x] Open-source licences page still opens.
- [x] Settings > Privacy and data: Online metadata master switch really selects TMDB vs SAMPLE +
      cache only; Load images Always/Wi-Fi only; Metadata language and region; Clear metadata cache
      with live size; Autoplay trailers Always/Wi-Fi only/Off.
- [x] Every setting persists, survives restart/restore, and is covered by a test; off/failure
      states are honest.
- [x] `docs/SETTINGS_AUDIT.md` updated and its static check passes.
- [x] Gate: `flutter analyze` 0, full tests green, debug APK green, commit
      `batch A6: M4 attribution and settings`.

## STEP 3 verification plan

1. Use the phone only if it is authorised (`RZ8N824RNGF`); airplane mode is a manual setting.
2. Token-backed build/device pass is NEEDS-FILE while `env/dev.json` is absent; run the SAMPLE
   fallback checks instead and say so plainly.
3. When a token exists: Home rails and every chip, scoped/universal search, Genres, filters from a
   See All, one movie and one series (trailer, seasons/episodes, cast, relations), Kids Mode,
   offline, About/Credits, and the T-checks regression subset.
4. Profile build: Home scroll cold and steady, one See All, one title page with
   `MOVEXA_FRAMES`, plus PSS memory.
5. Release split-per-ABI APKs; record exact bytes and SHA-256; no keystore or `key.properties`.
6. Write `docs/BATCH_A6_TRACE.md`, `docs/BATCH_A6_REPORT.md`, update `docs/SESSION_HANDOFF.md`.
7. Final scans: no token/key/env file in repo or history or logs; allowed hosts only; no
   provider/scraper/resolver/source system; no ad/payment SDK; no raw hex/font sizes outside the
   theme; no TMDB watch-provider calls; 143 companion packages byte-identical.
8. Stop before Batch B.

## STEP 3 outcome

- Device pass on `RZ8N824RNGF`: **23 PASS, 1 PARTIAL, 8 NEEDS-FILE**; the PARTIAL is the
  NEEDS-FILE TMDB logo, the NEEDS-FILE rows are live TMDB paths. Details in
  `docs\BATCH_A6_DEVICE_CHECKS.md`.
- Profile performance/PSS recorded; release split APKs built, hashed and the arm64 release
  installed; no `key.properties` or keystore (debug-signed verification build, A6-D23).
- `flutter analyze` 0; `flutter test` 472 passed; companion check 143 / 2,422 / 53,547,587 B;
  final scans clean apart from the recorded SAMPLE provider names and pre-existing theme literals.
- `BATCH_A6_TRACE.md`, `BATCH_A6_REPORT.md`, `BATCH_A6_DEVICE_CHECKS.md` and
  `SESSION_HANDOFF.md` written; state/plan/decisions updated; close-out committed.
- Live TMDB checks A6-L01–A6-L08 stay NEEDS-FILE until `env/dev.json` exists. Batch B is not
  started.

## Visual references

Frames were viewed from `D:\MOVEXA\visual_ref\dedupe\MOVEXA_LOOK\dedupe\unique\` (index
`D:\MOVEXA\visual_ref\INDEX_PC.md`). Screenshots decide look and proportions only; the kit decides
numbers and the spec decides behaviour.

| Screen | Screenshot IDs | What was matched | What differs on purpose and why |
|---|---|---|---|
| S04 Home | U-0001, U-0002, U-0017, U-0099 | Hero behind the status bar, quick tiles, rail header + See All, poster card shape, glass dock | Real TMDB posters/backdrops replace placeholders; no DUB/SUB badges on TMDB titles; nine rails and SAMPLE fallback keep the A5 structure |
| S05 Search | U-0009, U-0012 | Rounded search pill with filter button, recent-search chips, dark spacing | TMDB scoped/universal merge, 2-character minimum and no voice search; data rows come from TMDB when configured |
| S10 Genres | U-0091 | Two-column image tiles, label over artwork, 16:9 rhythm | Genre names come from TMDB; tile art stays the existing per-type set rather than copying reference posters |
| S11 See All | U-0005 | Dense poster grid, rating badge, title under card | A4 CR-59 two-pane layout wins over this older full-width frame; Filters V3 becomes data-driven for Movies & Series |
| S29 Title detail | U-0019, U-0026 | Hero at the top, title/meta stack, action stack, tabbed sections | TMDB backdrop and real seasons replace the reference's source/auto-resolve rows; no stream/download/provider UI; trailer is the official embed only |
| S40 Settings | U-0136 | Grouped dark rows with icon tiles and chevrons | Account/sources/download rows are not added; the metadata/privacy rows are the CR-76 change and follow the same row geometry |
| S55 About | U-0221 | Centred app mark, title/version, grouped contributor rows | MOVEXA identity and the TMDB attribution block; the third-party logo is used unmodified and the exact notice sits beside it |
| S80 Privacy | U-0218 | Switch rows with title + helper text and generous vertical spacing | No NSFW/source rows; CR-76 adds Online metadata, image loading, language/region and cache size with the same row style |
| S30 full-screen trailer | No visual reference | Existing player behaviour (A3 CR-50) | No redesign in A6; only the TMDB trailer source changes |

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Token absent | SAMPLE fallback stays exact; live checks marked NEEDS-FILE; fake-HTTP tests are the evidence |
| TMDB calls too broad | Typed endpoints only, allowlist test, no watch-provider/person endpoints, lazy pagination |
| Bad certification/Kids Mode leak | Allowlist-only gate, unknown hidden, genre + adult exclusion tested from fixtures |
| Cache grows or serves stale data | 12 h/24 h TTLs, 64 MB cap, 30-day absolute purge, stale-while-revalidate, visible cache size/clear |
| Logo cannot render | Text notice ships; logo NEEDS-FILE; never redraw |
| API changes | Typed models tolerate missing fields; fixtures pin the contract; mapping doc is the single reference |
