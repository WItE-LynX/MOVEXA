# Batch A3 — implementation plan (CR-48…CR-53)

**Written:** 3 December 2026. **Order:** fixed by the task; no reordering needed.
Each milestone ends with tests green, `flutter analyze` 0, a green debug APK, a commit
`batch A3: Mn <name>` and an updated `BATCH_A3_STATE.md`.

| Milestone | CR | Deliverable | Key files | Device check |
|---|---|---|---|---|
| M1 | CR-48 | Allowlisted network layer, AniList client + typed queries, cache/TTL/offline, mapping, Home rails, search/genres wiring, Kids Mode, Privacy and data settings | `lib/features/metadata/**`, `lib/core/network/**`, S04/S05/S10/S11/S29/S40/S80 wiring, manifest | Anime/Manga/Novel rails with real covers; search; offline cache; Kids Mode; cache size |
| M2 | CR-49 | Filter sheet V2: live count, tri-state genres, tags, ranges, presets, chips, persistence, validity | `lib/core/content/content_filters.dart`, shared filter sheet, See All/Search/Genres/provider | Filter counts/chips/presets on a real rail and search |
| M3 | CR-50 | Hero trailer: 5 s poster, official muted embed, audio/full-screen, pause rules, autoplay setting/fallback | `title_detail_screen.dart`, `trailer_screen.dart`, trailer embed widget, S80 | Poster→trailer, mute, audio, full screen, offline fallback |
| M4 | CR-51 | Sections V2: Episodes/Chapters, Cast, Relations, Details, Comments slot | `title_detail_screen.dart`, `lib/features/detail/**`, metadata detail models | Episodes season/language, cast, relations, details, official links |
| M5 | CR-52 | Comments thread, demo repository debug/profile, release designed state, Batch B spec | `lib/features/comments/**`, detail section, S75 | Demo comments in profile; release “Comments open soon” |
| M6 | CR-53 | Profile pencil/lift, dance animation (clean local matte), caption/share line, toggle | `profile_home_screen.dart`, `lib/features/profiles/**`, assets, S38 | Pencil, lifted layout at 3 sizes, dance loop, share sheet |

## Shared rules

- **Network:** one layer only; hosts in `14_NETWORK_AND_METADATA.md`. `INTERNET` permission.
  No content/stream provider, scraper, resolver, download or extraction. No secrets or keys.
- **Data:** missing AniList fields hide the UI; never fake languages, dubs, subtitles or
  synopses. Movies & Series stay local samples behind the same provider interface.
- **Offline/cache:** stale-while-revalidate; cache size and clear wired in Privacy and data.
- **Kids Mode:** adult flag, Hentai/Ecchi and mature tags are filtered before mapping.
- **Design:** shared scaffold/blocks, theme tokens only, loading/empty/error on every list,
  reduce-motion and Performance mode respected. No verified look exists for the new title
  sections or the dance layout; these are built from the spec + design system and flagged
  “no verified look” in the report.
- **Dance:** chroma-key matte using the solid green background of the supplied 20.1 s clip,
  12 fps, fixed crop, lossy WebP with alpha, ≤ 8 MB; ffmpeg/Pillow local only.

## Risks / judgement calls

1. AniList availability and rate limits during tests: all tests use a fake transport and
   fixtures; device checks may show cached/offline states if the phone has no network.
2. Trailer embed needs the platform webview/iframe; the worker uses the official embed page in
   an `InAppWebView`-free `WebView` only if the lightest option is already available. If no
   webview dependency is acceptable, the fallback is the system browser and the hero keeps the
   poster/play; this is logged as an ASK rather than faking playback.
3. No local matte model exists; the green-screen clip is clean enough for chroma key. If the
   generated alpha fails visual review, the dance becomes NEEDS-FILE with a placeholder.
4. Comments stay demo-only; release has no fake data.
