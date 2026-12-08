# TMDB mapping — Batch A6 (CR-74)

This document is part of the public contract for Movies & Series. Every Home
rail chip, Search scope and Filters V3 control listed here is backed by a real
TMDB query. A chip that cannot be expressed honestly is not listed and is
hidden, never faked.

Provider boundary for A6:

- Metadata and images only. No watch-provider/JustWatch data, no streaming
  availability, no direct-play sources, no resolvers, no scrapers and no user
  data are requested.
- Hosts are limited to `https://api.themoviedb.org` and
  `https://image.tmdb.org` by `NetworkAllowlist`. AniList stays in the tree but
  unconfigured.
- `include_adult=false` is added to every `discover/*` and `search/*` request.
- Requests use `Authorization: Bearer <TMDB_READ_TOKEN>` supplied only through
  `env/dev.json` and `--dart-define-from-file`; the token never appears in a
  URL, cache key or log line.
- Rate limit default is 20 requests/second. A 429 honours `Retry-After` (1–60 s)
  and falls back to exponential backoff with jitter. Identical in-flight
  requests share one future.
- Lists are cached 12 h, details 24 h. Stale entries are served while a refresh
  runs in the background; entries older than 30 days are purged, and the cache
  is capped at 64 MB.

Locale defaults: `language` comes from Content language (`en-US` fallback) and
`region` from the device locale (`en-IN` → `IN`, `IN` fallback). Both are sent
on TMDB requests.

## 1. Home rails and chips

`lib/features/metadata/data/tmdb_queries.dart` is the source of truth. When a
rail is opened with chip `all` and no See All filters, the natural endpoint is
used. Any other chip — or any active filter — becomes a `discover` query so the
constraints actually reach TMDB.

| Rail | Chip | TMDB request | Key parameters |
| --- | --- | --- | --- |
| `nowPlaying` | All | `GET /trending/all/day` | `page` — documented proxy (ASK-A6-1) |
| `trendingNow` | All | `GET /trending/all/day` | same |
| `recentlyReleased` | All | `discover/movie` + `discover/tv` | release/first-air date within 45 days, `vote_count.gte=10` |
| `recentlyReleased` | Movies | `discover/movie` | `primary_release_date` within 45 days |
| `recentlyReleased` | Series | `discover/tv` | `first_air_date` within 45 days |
| `recentlyReleased` | All Dramas | `discover/movie` + `discover/tv` | `with_genres=18` |
| `recentlyReleased` | K-Dramas | `discover/tv` | `with_origin_country=KR`, `with_genres=18` |
| `recentlyReleased` | Chinese Dramas | `discover/tv` | `with_origin_country=CN`, `with_genres=18` |
| `airingNow` | All | `movie/now_playing` + `tv/on_the_air` | `page` |
| `airingNow` | Movies | `movie/now_playing` | `page` |
| `airingNow` | Series | `tv/on_the_air` | `page` |
| `airingNow` | All Dramas | `discover/movie` + `discover/tv` | `with_genres=18`, date window |
| `airingNow` | K-Dramas | `discover/tv` | `KR`, `18`, air-date window |
| `airingNow` | Chinese Dramas | `discover/tv` | `CN`, `18`, air-date window |
| `trendingMovies` | All | `GET /trending/movie/day` | `page` |
| `trendingMovies` | Cinemas | `discover/movie` | `with_release_type=2\|3`, release date window |
| `trendingMovies` | Top Movies | `movie/top_rated` | `page` |
| `trendingMovies` | Popular Movies | `discover/movie` | `sort_by=popularity.desc` |
| `trendingMovies` | Bollywood | `discover/movie` | `with_origin_country=IN`, `with_original_language=hi` |
| `trendingMovies` | South Indian | `discover/movie` | `IN`, `with_original_language=ta\|te\|ml\|kn` |
| `trendingMovies` | Hollywood | `discover/movie` | `with_origin_country=US`, `with_original_language=en` |
| `trendingMovies` | New Bengali | `discover/movie` | `IN`, `bn`, recent release window |
| `trendingMovies` | New Punjabi | `discover/movie` | `IN`, `pa`, recent release window |
| `trendingMovies` | New Release | `discover/movie` | recent release window |
| `trendingSeries` | All | `GET /trending/tv/day` | `page` |
| `trendingSeries` | Top Series | `tv/top_rated` | `page` |
| `trendingSeries` | Popular Series | `discover/tv` | `sort_by=popularity.desc` |
| `trendingSeries` | Asian Drama | `discover/tv` | `with_genres=18`, Asian country group |
| `trendingSeries` | Indian Drama | `discover/tv` | `IN`, `18` |
| `trendingSeries` | K-Drama | `discover/tv` | `KR`, `18` |
| `trendingSeries` | C-Drama | `discover/tv` | `CN`, `18` |
| `trendingSeries` | Reality TV | `discover/tv` | `with_genres=10764` |
| `trendingSeries` | Western TV | `discover/tv` | US, GB, CA, AU, FR, DE |
| `trendingSeries` | Pakistani TV | `discover/tv` | `PK` |
| `trendingSeries` | Turkish TV | `discover/tv` | `TR` |
| `trendingSeries` | New Release | `discover/tv` | recent first-air window |
| `topRated` | All | `movie/top_rated` + `tv/top_rated` | `page` |
| `topRated` | Movies | `movie/top_rated` | `page` |
| `topRated` | TV Series | `tv/top_rated` | `page` |
| `topRated` | All Dramas | `discover/movie` + `discover/tv` | `18`, `vote_count.gte=100` |
| `upcoming` | All | `movie/upcoming` + `discover/tv` | TV `first_air_date.gte=tomorrow` |
| `upcoming` | Movies | `discover/movie` | `with_status=2\|3\|4`, future release |
| `upcoming` | TV Series | `discover/tv` | `with_status=1\|2`, `first_air_date.gte=tomorrow` |
| `upcoming` | Dramas | `discover/movie` + `discover/tv` | `18`, upcoming status + dates |
| `recommended` | All | `GET /trending/all/week` | `page` — free, non-personalised fallback |
| `recommended` | All, library genres known | `discover/movie` + `discover/tv` | `with_genres` = top 3 recognised local-library genres |
| `recommended` | Movies | `discover/movie` | popularity, movie only |
| `recommended` | TV Series | `discover/tv` | popularity, TV only |
| `recommended` | Dramas | `discover/movie` + `discover/tv` | `18` |

Chip order and labels are mirrored from `RailCatalogue`; the M2 test asserts
that every local Movies & Series chip has a remote criterion and that the order
matches. `nowPlaying` and `trendingNow` have no chips, so they expose no left
pane.

Natural sort defaults apply only when the sheet still has the default
“Popular” sort: Top rails sort by rating, Recently Released and Upcoming by
newest, everything else by popularity. Choosing any other sheet sort overrides
this.

## 2. Filters V3 → TMDB

Remote mode shows Sort, Year, Status, Minimum score, Format, Genres, Original
language, Country and Length. Season and Audio language are hidden because TMDB
has no season-level or audio-track metadata for this product. The existing
Apply, chips, Reset and persistence behaviour is unchanged.

| Sheet field | TMDB parameter | Encoding |
| --- | --- | --- |
| Sort | `sort_by` | `popular` → `popularity.desc`; `trending` → `popularity.desc`; `newest` → `primary_release_date.desc` / `first_air_date.desc`; `rating` → `vote_average.desc` (+ `vote_count.gte=50`); `az` → `original_title.asc` / `original_name.asc` |
| Year preset or range | `primary_release_date.gte/lte` (movie), `first_air_date.gte/lte` (TV) | ISO dates; custom range uses the chosen years |
| Status | `with_status` | Finished → movie `5` / TV `3`; Airing/Ongoing → TV `0`; Upcoming → movie `2\|3\|4`, TV `1\|2`; Cancelled → movie `6`, TV `4` |
| Minimum score | `vote_average.gte` + `vote_count.gte=50` | score 0–10; a 0 score is treated as unset |
| Format | movie/TV target selection | Movie → `discover/movie`; Series → `discover/tv`; both → both endpoints |
| Genres | `with_genres` | TMDB genre ids joined with `\|` (OR) |
| Excluded genres | `without_genres` | ids joined with `,` (AND); Kids Mode Horror `27` is preserved |
| Original language | `with_original_language` | ISO 639-1 codes joined with `\|` |
| Country | `with_origin_country` | ISO 3166-1 codes joined with `\|` |
| Length | `with_runtime.gte/lte` | minutes; Short ≤ 60, Medium 61–150, Long ≥ 151 |

See All precedence: the sheet wins for a field it sets; otherwise the chip's
constraint applies. The rail's movie/series type always wins, so a TV format
cannot leak into “Trending Movies”. Applying a filter switches the rail from its
natural endpoint to `discover`, so no selected filter is silently dropped.

`Country` values are the app's existing country vocabulary mapped through
`tmdbCountryCode` (`India` → `IN`, `United States` → `US`, …). Unknown labels
are not sent. Multi-country chips use `|` (OR). Languages are mapped through
`tmdbLanguageCode` (`Hindi` → `hi`, `Tamil` → `ta`, …).

## 3. Search

- Scope: `GET /3/search/multi?query=<q>&page=<n>&include_adult=false`.
- The query must be at least 2 characters; typing is debounced by 400 ms.
- Scoped search asks only the selected content type. Universal search merges
  TMDB Movies & Series with the other types, grouped by type, without changing
  the app-wide content selection.
- When TMDB is configured it owns Movies & Series: SAMPLE movie/TV hits are
  removed rather than mixed with live rows.
- A failed request keeps whatever local hits remain. No retries beyond the
  client's normal 429 handling and no user-visible provider details.

## 4. Genres

TMDB genre names are the union of `GET /3/genre/movie/list` and
`GET /3/genre/tv/list`. In live mode Genres shows only that union (no SAMPLE
mix); tapping a tile opens See All with `discover` filtered by that genre. The
existing tile art is retained. SAMPLE genres remain the offline fallback.

## 5. Kids Mode

Kids Mode adds certification and genre constraints at query time and still
filters the response:

- movies: `certification_country=US`, `certification.gte=G`,
  `certification.lte=PG`;
- TV: `certification_country=US`, `certification.gte=TV-Y`,
  `certification.lte=TV-PG`;
- `without_genres=27` (Horror);
- `adult=false` rows only, plus a title-level certification check for details
  and search where certification is available.

Unknown or missing certification is hidden rather than assumed safe.

## 6. Details, seasons and trailers

- `GET /3/movie/{id}` or `GET /3/tv/{id}` with
  `append_to_response=credits,videos,images,recommendations,similar,external_ids,release_dates,content_ratings`.
- Details are cached 24 h; list responses 12 h.
- The details payload enriches the sparse list entry: title, overview, tagline,
  rating (zero votes stays unrated), runtime/episode runtime, status, genres,
  origin, original language, poster/backdrop (hero uses `original`) and the
  official trailer id. Missing values keep the list value; nothing is invented.
- TV seasons come from the details payload. Selecting a season calls
  `GET /3/tv/{id}/season/{season_number}`; each episode shows its still,
  number, name, air date, runtime and overview. Episode stills use the same
  `image.tmdb.org` allowlist. Missing episode fields stay hidden.
- A movie uses the same Play action as a series: the requested title is
  resolved through installed sources. TMDB itself never streams, scrapes or
  provides a direct-play repository. There is no local media picker entry on
  the title page.
- Cast comes from `credits.cast`: actor name plus the character they play.
  TMDB has no dub track data, so no voice/language selector is shown for these
  titles.
- Relations keep the collection parts, recommendations and similar titles in
  three separate groups. A collection part opens the normal title page.
- Details shows runtime, status, genres, networks, production companies, origin
  countries, original and spoken languages, certification, dates, score with
  vote count and popularity. Empty fields are omitted.
- Trailers are official embedded YouTube videos from `videos` (`site=YouTube`,
  type `Trailer`/`Teaser`), opened in the existing in-app player. No direct
  media URL, resolver, scraper or third-party playback source is used.
- The title page and hero footer read exactly `Metadata provided by TMDB`.
- Ratings with zero votes show no score pill and sort as unrated.

## 7. Attribution

About/Credits shows the approved TMDB logo from the supplied user file,
unmodified, plus the exact notice:

> This product uses the TMDb API but is not endorsed or certified by TMDb.

If the logo asset cannot be rendered by the current stack it stays NEEDS-FILE;
the exact text notice is always shown. The logo is never redrawn or recoloured.

## 7a. Metadata language and region

- Settings > Privacy and data > Metadata language starts from Content language,
  persists as `metadata_prefs.language`, and is mapped to a TMDB tag through
  `TmdbConfig.languageForContentLanguage` (`Hindi` → `hi-IN`).
- Metadata region starts from the device ISO region (`en-IN` → `IN`) and falls
  back to `IN`; it persists as `metadata_prefs.region`. Invalid values are
  ignored.
- Both values are sent as `language` and `region` on every request and are part
  of every cache key, so changing either cannot serve another locale's cached
  payload. `MetadataService.updateMetadataLocale` applies the change without an
  app restart.
- Region drives certification/release-date selection first; language drives
  titles, overviews, genre names and other text fields. Artwork URLs do not
  change with locale.

## 8. Known limitations / ASK list

- **ASK-A6-1:** `nowPlaying` and `trendingNow` use `trending/all/day` as a
  documented proxy; TMDB has no single “now playing in every region” feed.
- List payloads commonly omit `status` and movie `origin_country`. The mapper
  leaves unknown values empty; See All never re-filters live rows by local
  fields that TMDB did not send.
- TMDB has no dub/subtitle availability, watch providers or JustWatch data in
  this build. Streaming rows and provider pages remain SAMPLE.
- A release APK carries the read token and is extractable. A public release
  needs a backend proxy; see `SECURITY_NOTES.md`.
- AniList serves Anime, Manga and Novels separately and is never mixed with
  TMDB results; TMDB still owns Movies & Series.

## 9. Verification

`test/batch_a6_m1_test.dart` covers the data layer (allowlist, auth header,
rate limiting, 429/backoff, cache, dedupe, mapping, Kids Mode).
`test/batch_a6_m2_test.dart` covers chip order/coverage, rail queries, sheet
precedence, sort defaults, search gating, genre sourcing and remote See All
paging. `test/batch_a6_m3_test.dart` covers details, seasons, cast, relations,
trailer and footer. `test/batch_a6_m4_test.dart` covers locale persistence and
the request/cache-key wiring, Privacy Centre controls, cache size/clear, the
exact notice and the licence page. Tests use a fake transport and fixtures; no
test opens a socket.
