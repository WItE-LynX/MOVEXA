# Batch A6 — decisions log

**Updated:** 6 December 2026
**Format:** ID | decision | why | how to change.
**Rule:** open questions go to the final ASK list; they never block the build.

| ID | Decision | Why | How to change |
|---|---|---|---|
| A6-D01 | Use `D:\MOVEXA\prompts\BATCH_A6_ TMDB . md\batch a6.txt` as the A6 brief. | The requested `BATCH_A6_TMDB.md` path is absent; the only matching brief is the 27-line file in that folder. | Put the canonical brief at the named path and re-run preflight. |
| A6-D02 | Treat the brief's garbled rule 4 as the no-source boundary: no visible provider, extension, repository, scraper, resolver, content-detector, source catalogue or direct-play feature; trailers use the official embedded player only. | The sentence is unreadable but its keywords match the standing D-TOK-40/D-TOK-70 boundary. | Owner supplies corrected wording; update this row and the TRACE. |
| A6-D03 | `env/dev.json` is absent, so no token-backed build or live TMDB device check is possible. The app must fall back to SAMPLE exactly as before. | The secret rule forbids opening the only `env/` file because it has a nonstandard name; the token was never available. | Put the real token at `env/dev.json` and rebuild with `--dart-define-from-file=env/dev.json`. |
| A6-D04 | Configure only `TmdbProvider` when the compile-time token is non-empty; otherwise leave `MetadataService` unconfigured. AniList code stays in the tree but is never wired. | A4 disabled AniList at the owner's request; A6 must not re-enable it or change non-Movies behaviour. | Re-add the AniList provider wiring behind its own flag in a later batch. |
| A6-D05 | The Now Playing rail uses `trending/all/day` as a documented proxy. | TMDB has no live viewership/usage endpoint, and the rail must not fabricate live numbers. | Replace with a real usage service if the owner supplies one; ASK list. |
| A6-D06 | Streaming services, their See All and S52/S91 stay on SAMPLE data; no TMDB watch-provider endpoint is called. | TMDB watch-provider data is JustWatch-sourced and needs separate attribution; it is explicitly out of scope. | Add a licensed provider source and the required attribution in a later batch; ASK list. |
| A6-D07 | Map Content language `English` to `en-US`; default region to `IN` when the device region is unavailable. Log both once per client configuration. | CR-73 requires language/region parameters, a default and a log; these are the brief's defaults. | Change the central mapping table in `TmdbConfig`; no screen code changes. |
| A6-D08 | Kids Mode passes only G, PG, TV-Y, TV-Y7, TV-G, TV-PG and known equivalents; unknown certification is hidden. | Conservative child-safety reading of CR-74; TMDB ratings are region-dependent and sometimes missing. | Extend or narrow the allowlist constant and its tests. |
| A6-D09 | The TMDB logo folder has one SVG. Ship it unmodified only if an existing renderer can display it; otherwise ship the exact text notice and list the logo as NEEDS-FILE. Never redraw or recolour it. | Visual rule R5 and CR-76 forbid copying, drawing or modifying brand artwork. | Add an approved SVG renderer or supply a PNG from the owner's files. |
| A6-D10 | TMDB titles show no DUB/SUB/language badge, title suffix or audio filter; the original language appears only in Details. | TMDB has no dub/subtitle availability data; CR-73 forbids faking it. | Add a licensed availability feed later. |
| A6-D11 | "Play your own file" on a movie detail opens the existing local media picker only; it never resolves, scrapes or streams content. | CR-75 and the standing no-source rule allow a local file but no direct-play repository. | Do not change without an owner decision and a new source-boundary review. |
| A6-D12 | Keep the existing 64 MB metadata cache cap and add an absolute 30-day age purge for every TMDB entry. | CR-73 requires a size cap and a 30-day purge independent of TTL. | Change the constants in `FileMetadataCache` and the TMDB cache policy. |
| A6-D13 | Region defaults to the device locale when it carries an ISO-3166 alpha-2 code (`en-IN` → `IN`); otherwise `IN`. Language still follows Content language. | Matches spec section 4 language/region rule without a locale plugin. | Change `TmdbConfig.regionFromLocale`; no screen changes. |
| A6-D14 | A TMDB title with zero votes maps to rating `0` and no score; the rating pill and rating sort treat `0` as unknown. Unknown certification stays hidden in Kids Mode. | CR-73 says rating comes from `vote_average`; zero-vote items must not rank or display as `0.0`. | Change the vote-count guard in `tmdb_mapping.dart`. |

## Open items for the final ASK list

1. `env/dev.json` / live token: needed for token-backed device checks and the release APK.
2. TMDB logo: one SVG only; PNG or an approved SVG renderer is needed if the current stack cannot render it.
3. Now Playing proxy: confirm `trending/all/day` or supply a live usage source.
4. Streaming provider data: confirm SAMPLE stays, or license a provider feed plus JustWatch attribution.
5. Backend proxy: required before a public release because a client-embedded key can be extracted.
