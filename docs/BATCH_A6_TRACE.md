# Batch A6 — trace

**Date:** 6 December 2026
**Task:** Batch A6 — connect Movies & Series to TMDB for metadata and images only
(CR-73–CR-76), preserving the fully free product.
**Start:** `c41f541` (Batch A5 close-out), tag `batch-a6-start`.
**Status:** STEP 0–3 complete. Live TMDB device checks and the token-backed release remain
NEEDS-FILE while `env/dev.json` is absent. Batch B is not started.

## Commit trail

| Repo | Commit | Subject | Contents |
|---|---|---|---|
| App | `a8ce989` | `batch A6: STEP 0 safety and state` | Start tag, backup record, `.gitignore`, `env/dev.example.json`, state/plan/decisions/security notes |
| App | `5339dd4` | `batch A6: STEP 1 plan, decisions and security notes` | CR mapping, decisions, security notes, mapping skeleton |
| App | `65abcf2` | `batch A6: M1 TMDB data layer` | CR-73 config/models/client/mapping/provider/cache/transport, fake-HTTP tests, docs |
| App | `bf71a32` | `batch A6: M2 rails search genres filters` | CR-74 rails/chips, search, genres, filters, Kids Mode, prefetch, mapping doc, tests |
| App | `22d18f7` | `batch A6: M3 details and seasons` | CR-75 hero/trailer, season selector, episodes, local-file entry, cast, relations, details, footer, tests |
| App | `632d067` | `batch A6: M4 attribution and settings` | CR-76 About/Credits notice, privacy/metadata settings, cache controls, settings audit, tests |
| App | close-out | `batch A6: STEP 3 device, performance and release verification` | Device checks, trace, report, handoff, state/plan/decisions updates, final scans |
| Spec | `fb076fe` | `batch A6: record CR-73-CR-76 and TMDB network spec` | CR register, locked decisions D-TOK-73–D-TOK-82, network/metadata spec, README counts |

## What changed

### M1 — CR-73 TMDB data layer

- Added `tmdb_config.dart`, `tmdb_models.dart`, `tmdb_client.dart`, `tmdb_mapping.dart`
  and `tmdb_provider.dart`; `TitleMetadataBundle` carries an optional typed
  `TmdbTitleDetails`.
- One HTTPS GET seam through the existing network layer, Bearer auth, `include_adult=false`,
  `language`/`region`, 15 s timeout. Endpoints: trending, movie/TV lists, discover,
  `search/multi`, details with `append_to_response` (credits, videos, images,
  recommendations, similar, external ids, release dates, content ratings), TV seasons and
  episodes, genres and configuration.
- Rate limit defaults to 20 req/s (one constant); 429 honours `Retry-After` and backs off
  with jitter; identical in-flight requests dedupe. Lists cache 12 h, details 24 h,
  configuration/genres 24 h, with stale-while-revalidate, a 64 MB cap and an absolute
  30-day purge. No bulk download.
- Mapping covers Movie/Series, origin, original language, region-first certification,
  zero-vote rating, runtime/episodes, status, genres, networks/companies, collection,
  official YouTube trailer and external ids. No DUB/SUB badge, audio filter or profile
  images. Kids Mode uses the conservative certification/genre gate.
- `TmdbProvider` implements home (nine rails), search, browse, details and genres for
  `ContentType.movieTv` only; `MetadataService` gained `browse()`. Other types keep their
  A5 path. AniList stays in the tree but is not wired.

### M2 — CR-74 rails, search, genres, filters

- `main()` configures only `TmdbProvider` when the compile-time token is non-empty;
  otherwise the SAMPLE catalogue is untouched. A debug-only `SAMPLE catalogue` pill marks
  the no-token state; profile/release omit it.
- Home keeps the nine CR-57 rails and chip order. Every chip maps to a real query in
  `tmdb_queries.dart`; `docs/TMDB_MAPPING.md` records rail | chip | endpoint | parameters.
  Unsupported chips are hidden. Now Playing uses `trending/all/day` as the documented
  proxy.
- Rails use their natural endpoint only for `all` with no active filter; any chip/filter
  becomes `discover`. Sheet fields override conflicting chip fields; the rail's
  Movie/Series type wins. Rail default sorts apply only while the sheet sort is still
  Popular. Upcoming TV starts tomorrow.
- Scoped search uses `search/multi`, minimum two characters and a 400 ms debounce.
  Universal search merges TMDB with the other types by type without changing the app-wide
  content selection; SAMPLE movie/TV hits are dropped when TMDB is configured.
- Genres uses only the TMDB movie+TV union when live and keeps the existing tile art.
  Remote See All keeps the CR-59 two-pane layout, merges chip and sheet filters, dedupes
  pages and loads the next page at about 70 % scroll. Upcoming images are precached at
  display size.
- Filters V3 remote mode shows Sort, Year, Status, Minimum score, Format, Genres,
  Original language, Country and Length; Season and Audio language stay hidden.
  Apply count, chips, Reset, persistence and two-pane See All are unchanged. Kids Mode
  adds certification and Horror exclusions and preserves the Horror exclusion.
- Decisions A6-D15–A6-D18 record filter precedence, natural-sort/search gating, the
  recommended fallback and the live genre union.

### M3 — CR-75 details, seasons and trailer

- The title page starts from the sparse list entry and replaces only fields TMDB supplied;
  missing fields keep the list value. The hero uses the `original` TMDB backdrop and
  re-resolves the trailer only when the id/adult flag changes. No usable official trailer
  keeps the poster + play state.
- TV details show a real TMDB season selector. The first season loads automatically,
  including when the details bundle arrives after the Episodes tab was built. Episodes
  show still, number, name, air date, runtime, score and overview; missing fields stay
  hidden. Failed season loads offer Retry.
- Movies show one `Play your own file` entry that opens the existing local picker. No
  stream, resolver, scraper, provider list or direct-play repository is added.
- Cast comes from `credits.cast` with actor and character; a TMDB entry without a
  character hides that line. Relations keep collection parts, recommendations and similar
  in separate groups. Details show runtime/episodes, status, genres, networks, companies,
  origin, languages, certification, dates and score/votes, omitting empty fields.
- Like, save sheet, notification settings and comments are unchanged. The official embed
  keeps the A5 autoplay/reduce-motion/Kids Mode/full-screen gates. Footer reads exactly
  `Metadata provided by TMDB`.
- Decisions A6-D19–A6-D21 record details enrichment, late season loading and hero
  re-resolution.

### M4 — CR-76 attribution and settings

- About and Contributors show the exact notice `This product uses the TMDb API but is not
  endorsed or certified by TMDb.` About names TMDB for Movies & Series metadata and
  artwork and opens the existing open-source licence page. Contributors keeps its static
  licence rows and provider marks.
- The supplied logo is an SVG and no SVG renderer is in the stack, so the logo remains
  NEEDS-FILE under A6-D09; the exact text notice ships and no substitute artwork was
  drawn.
- Privacy Centre names TMDB for Movies & Series and SAMPLE when Online metadata is off.
  It adds Metadata language (backed by ContentLanguageList) and Metadata region (device
  region preselected). Online metadata, Load images, Clear metadata cache with live size
  and Autoplay trailers remain in the same card.
- `metadata_prefs.language` defaults to Content language and `metadata_prefs.region` to
  the device ISO region (fallback `IN`). Both persist, reject invalid values and reset
  with Reset all settings. `AppSettingsController` receives the device region from
  `main()`; `TmdbConfig.fromEnvironment` uses the stored values at startup.
- `TmdbClient` keeps mutable language/region; every request sends them and every cache
  key includes them, so a Settings change takes effect without a rebuild.
  `docs/SETTINGS_AUDIT.md` records the keys, defaults, readers and tests.
- Decision A6-D22 records the runtime locale override; A6-D23 records that the STEP 3
  release APKs are debug-signed verification builds.

### Specs and docs

- `SPEC_V2\12_CHANGE_REQUESTS.md`: CR-73–CR-76 with acceptance notes.
- `SPEC_V2\00_DECISIONS_LOCKED.md`: Batch A6 addendum (D-TOK-73–D-TOK-82).
- `SPEC_V2\14_NETWORK_AND_METADATA.md`: two TMDB hosts, rate/cache/Kids Mode rules and
  updated counts.
- `SPEC_V2\00_README.md`: Batch A6 and the CR-01–CR-76 register.
- App: `BATCH_A6_STATE.md`, `BATCH_A6_PLAN.md`, `BATCH_A6_DECISIONS.md`,
  `TMDB_MAPPING.md`, `SETTINGS_AUDIT.md`, `SECURITY_NOTES.md`, this trace, the report,
  the device checks and `SESSION_HANDOFF.md`.

## Verification evidence

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | **0 issues** (final re-run, 6 Dec) | `build_logs\a6_final_analyze.txt` |
| `flutter test` | **472 passed** (67 A6 tests: 21 M1, 23 M2, 12 M3, 11 M4) | `build_logs\a6_final_tests.txt` |
| Companion assets | **143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra** | `python tools\generate_companion_assets.py --check` |
| Secrets / env / keystores | `env/dev.json` absent and ignored; only `env/dev.example.json` and `android/key.properties.example` tracked; no token/JWT text in sources; `C:\MOVEXA_KEYS` untouched | `build_logs\a6_final_scans_final.txt` |
| Network allowlist | AniList + exactly `api.themoviedb.org` and `image.tmdb.org`, plus the existing YouTube embed/image hosts; HTTPS and default port only; cleartext disabled | `lib\core\network\network_allowlist.dart`, scans |
| Watch-provider / JustWatch | No TMDB watch-provider call in A6 surfaces; the only `JustWatch TV+` hit is pre-existing A5 SAMPLE streaming-provider data | scans |
| Ads / payments / analytics | No SDK or dependency; only official provider names containing “Premium” (ITVX, Paramount+, YouTube) | `pubspec.yaml`, scans |
| Scraper / resolver / source system | None in the metadata or settings surfaces; Sources remains the A5 shell; local-file playback only | scans |
| Raw hex / font sizes | No raw hex or numeric `fontSize` added by A6; pre-existing functional literals outside the theme are unchanged | diff scan |
| Android permissions | `INTERNET` only; `cleartextTrafficPermitted=false` | `AndroidManifest.xml`, network config |
| Profile APK | **188,286,461 B**, SHA-256 `A19080F66EC2E4F81AD4E8799B8C9FAEFC5593B1CB0B0DB74A75143965759027` | `build_logs\a6_build_profile.txt` |
| Release split APKs | arm64 **94,576,749 B**, SHA-256 `735D3C36A44F718BC3603A5A610E705F70988A2DE291A5055FB6A8BC5EA54E74`; armeabi-v7a **92,267,905 B**, SHA-256 `BCDB95E75A4EAAFB9E20C101707AFB87FAF891742DE1FCDDAA1F6B7B48BE6230`; x86_64 **96,100,105 B**, SHA-256 `82A1BBFABCCC632A4CE3E1CA3473B1B13DFF0026B752EB59A20C0E1472DDBBC4` | `build_logs\a6_build_release_split.txt` |
| Release signing | `CN=Android Debug`, certificate SHA-256 `e739ad1a7dd010311e8b3fed3525d5dff080ea006db893d31f2f8ed034fe86eb`; no `key.properties`/keystore | `build_logs\a6_final_scans_final.txt` |
| Device pass | **23 PASS, 1 PARTIAL, 8 NEEDS-FILE**; SAMPLE Home/search/genres/filters/details, Privacy Centre, About/Contributors, debug pill, offline, performance/PSS, release install | `docs\BATCH_A6_DEVICE_CHECKS.md` |
| Live TMDB | **NEEDS-FILE** while `env/dev.json` is absent | device checks A6-L01–A6-L08 |

## Notes

- No live TMDB request, token-backed build or token-backed device capture was made. The
  client is covered by fake-HTTP tests and hand-written fixtures; the app uses the SAMPLE
  catalogue exactly as before when the token is empty.
- The TMDB logo is NEEDS-FILE: the supplied file is SVG and the stack has no SVG renderer.
  The exact notice ships; no logo was drawn, recoloured or substituted.
- “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” are official provider names
  in A5 sample data; they are not MOVEXA entitlements. “JustWatch TV+” is likewise a
  pre-existing SAMPLE streaming-provider name, not TMDB watch-provider data.
- A token inside a release APK is extractable. A public release needs the backend proxy
  recorded in `SECURITY_NOTES.md` and the ASK list.
- No Batch B work, source installer, extension, repository, scraper, resolver,
  content-detector, source catalogue, remote code or direct-play repository is included.
