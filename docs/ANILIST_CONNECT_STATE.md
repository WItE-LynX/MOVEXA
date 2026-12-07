# AniList connect — state

**Updated:** 6 December 2026
**Task:** connect the existing AniList metadata provider so Anime, Manga and
Novels use live AniList metadata alongside the completed TMDB Movies & Series
work.
**Position:** code, tests and live API checks are done. APK rebuild and the
device pass are the remaining steps. **Batch B is not started.**

## Routing

`MetadataService` now holds two providers instead of one:

| Provider | Field | Serves | Token |
|---|---|---|---|
| TMDB | `provider` | `ContentType.movieTv` | `TMDB_READ_TOKEN` via `env/dev.json` |
| AniList | `animeProvider` | `anime`, `manga`, `novel` | none; public GraphQL |

`_providerFor(type)` is the single routing point. `canServe(type)`,
`home`, `search`, `browse`, `genres(type:)` and `details` all use it. Details
route by id prefix: `tmdb-movie-*` / `tmdb-tv-*` to TMDB and `anilist-*` to
AniList. `moviesOnline` still means "TMDB is configured and online"; it no
longer implies anything about the other three sections.

The direct test seam `MetadataService.instance.provider` still works. Tests
that assign one provider keep the old AniList-only fallback in
`_providerFor`, so no existing test needed a rewrite.

## What changed

- `main.dart` always wires `AniListProvider` and wires `TmdbProvider` only
  when the compile-time token is present. The debug line reports
  `providers=tmdb,anilist` or `providers=anilist`.
- `MetadataService.configure` accepts either provider (or both) and no longer
  requires TMDB.
- AniList cache keys are namespaced with `anilist:` so they cannot collide
  with TMDB list/detail keys in the shared `FileMetadataCache`.
- Novel queries use `format: NOVEL`; manga queries use `format_not: NOVEL`
  (on `MANGA`) so novels do not leak into Manga Home, search or browse.
- AniList search accepts a `$format`/`$formatNot` variable. Novel search asks
  for `NOVEL`; manga search excludes it.
- `GenresScreen` treats every section as remote when its provider can serve
  it. AniList genres drive Anime/Manga/Novel tiles; TMDB still owns
  Movies & Series. A failed AniList genre collection falls back to the local
  genre vocabulary for those three sections instead of blanking the screen.
- `SeeAllScreen` now uses the active type for remote pages. Movies & Series
  keep the TMDB `TmdbBrowseParams`/rail path; Anime/Manga/Novel map the shared
  filter sheet onto AniList arguments (excluded genres via `genre_not_in`,
  one format/status/season, score ×10, tag names for demographics, AniList
  sorts). Remote entries are tagged with the real content type, not hardcoded
  `movieTv`.
- Home rail chips are back for every AniList section. The provider now answers
  `rail(railId, chipId, type)` with a real GraphQL query instead of filtering
  only the rail's first page on the device. Anime kind chips map to
  `countryOfOrigin` (Japan/Donghua/Korean/Western), classic decades map to
  `startDate_greater/lesser`, fresh-release chips map to start-date windows,
  format chips map to `format_in`, status chips to `status_in`, genre/tag/
  demographic/colour chips to `genre_in`/`tag_in`, and episode/chapter chips to
  the matching range arguments. Novels always add `format_in: [NOVEL]`; manga
  always adds `format_not: NOVEL`. Recommended For You merges the library's
  genres from `ContentFilters` into the live rail query. Unsupported facets are
  dropped rather than guessed, and the server result is not re-filtered on the
  device.
- `MetadataService.rail/railResult` now take a `ContentType` and route to the
  matching provider, so Home chips no longer assume TMDB.
- The debug-only `SAMPLE catalogue` pill now keys off `canServe(activeType)`,
  so an AniList-only build no longer claims every section is live.
- `test/anilist_metadata_test.dart` adds routing, novel/manga query,
  AniList-only fallback, rail-chip query mapping, all-chips-render and
  Genres → See All widget coverage.

## Verification

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze` | 0 issues | `build_logs\anilist_chips_analyze4.txt` |
| `flutter test` | **497 passed** (11 AniList routing/query/chip tests) | `build_logs\anilist_chips_tests_full3.txt` |
| Live AniList Home | anime 9 rows × 24, manga 9 × 24, novel 9 × 24 | `build_logs\anilist_live_check.txt` |
| Live AniList Search | anime 20, manga 20, novel 13 hits for `reincarnation` | same |
| Live AniList Genres | 19 genres | `build_logs\anilist_live_check2.txt` |
| Live AniList browse | novel + Fantasy + score ≥ 70 → 24 titles; manga `format_not`/`genre_not_in` accepted | `anilist_live_check2.txt`, `anilist_live_manga_args.txt` |
| Live AniList rail chips | classic 90s, Isekai/Reincarnation, manhwa and NOVEL Fantasy queries all return the right media | `build_logs\anilist_live_rail_chips.txt` |
| Live AniList details | `anilist-1` Cowboy Bebop, 5 relations, 12 cast | same |

The live checks ran from the dev machine against `graphql.anilist.co` through
the production client and allowlist. The first run hit AniList's public 429
after several heavy Home queries; a second run after the window passed
succeeded for genres, novel browse and details. The client's existing
`Retry-After`/token-bucket path handles that in normal use, and Home is cached
for 6 hours.

## Builds

| APK | Bytes | SHA-256 |
|---|---:|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | 188,417,533 | `9D35C495F92E68FCF2F3C5F452781B6E65CAE610E838546283A8DD08AE45AEAC` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | 94,707,873 | `EAC1EA1020401DE19A07B86DF4467D8425737E80D15B5E9C5AE8DE4C6D8ECEDE` |
| `build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` | 92,382,645 | `6280B30373EE53A3F6D19F567FB2F9CA2C55F85E6F335C23D3D94A3EDAC01407` |
| `build\app\outputs\flutter-apk\app-x86_64-release.apk` | 96,231,229 | `CAEAE694DBA6B61880D694CD3B641A7E2C41B7ECF82EBEE0306E215119B64B18` |

## Device pass (in progress)

`RZ8N824RNGF` reconnected on 7 December 2026. The profile build is installed
(`lastUpdateTime=2026-12-07 00:25:56`) and the pass is running:

1. Install the profile build with `adb install -r -d`. **DONE**
2. Anime Home: live heroes/rails, no `SAMPLE catalogue` pill in debug. **DONE**
3. Anime rail chips: full chip set visible again. `Trending Now` shows
   All / Japanese Anime / Donghua / Korean / Western; `Fresh Releases` shows
   All / Today / This Week / This Month / Japanese…; `Airing Now` shows the
   four origin chips; `Top Rated` shows All / Series / Movies / OVA; and
   `Coming Soon` shows All / Next Season / This Year / Announced. Tapping
   **Donghua** selected the chip, showed skeletons, then live Chinese titles
   (`Lord of Mysteries`, `Guimi Zhi Zhu`, `Renegade Immortal`, `To Be Hero X`).
   **DONE**
4. Manga Home: chips are full again — All / Manga / Manhwa / Manhua / Webcomic
   (Webcomic was previously missing). **DONE**
5. Novel Home chips: **PENDING** — the phone disconnected again before the
   Novel section was reopened on this build. The provider path is shared with
   Anime/Manga and covered by the rail tests.
6. Scoped and universal search for anime/manga/novel. **DONE in the previous
   live pass; not re-run on this build.**
7. Genres for each section, then a genre See All page and one more page.
   **DONE in the previous live pass; not re-run on this build.**
8. AniList details: relations, cast, streaming episodes, links, footer.
   **DONE in the previous live pass.** Two detail pages were also opened on
   this build while tapping rails and showed live AniList metadata.
9. Kids Mode: Hentai/Ecchi/mature tags hidden on all three sections.
   **PENDING.**
10. Pull captures to `visual_ref\verify\` and clean `/sdcard/MOVEXA_TEST/`.
    Captures are pulled (`an_10`–`an_26`); the phone directory still needs
    cleaning after the next reconnect.

## Safety

- `env/dev.json` was never read, printed, copied or committed. Builds use only
  `--dart-define-from-file=env/dev.json`.
- The network allowlist is unchanged: `graphql.anilist.co` and the AniList
  image hosts were already allowed; HTTPS and default port only.
- No provider, extension, scraper, resolver or source catalogue was added.
  The app stays free. Batch B was not started.
- Captures stay out of git. `/sdcard/MOVEXA_TEST/` remains the only phone
  capture directory and is cleaned after pulling.

## Open items

1. **Device pass:** blocked on the phone reconnecting.
2. **TMDB logo:** still NEEDS-FILE; no PNG was added.
3. **AniList rate limit:** the public endpoint returned 429 after a burst of
   nine-alias Home queries. Normal use is one Home query per section per six
   hours, and the client retries with `Retry-After`; a token/proxy is not
   required for the app but would raise the ceiling.
4. **See All from a Home rail** for Anime/Manga/Novel still opens the fetched
   rail (or chip) as a static grid; genre See All pages use live AniList
   paging. Rail paging can be added later by passing `railId`/`chipId` into
   the See All remote path.
