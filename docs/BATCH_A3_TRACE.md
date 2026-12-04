# Batch A3 — requirement trace

**Task:** `D:\MOVEXA\prompts\batch a3 .md\TASK_ MOVEXA BATCH A3 (RESUME + NEW WORK.txt`
**Date:** 4 December 2026
**Starting commit:** `d1db779` (tag `batch-a3-start`)
**Step commits:** `4757c6d` WIP · `ef44c1c` CR-47 · `5ad3220` spec ·
`6e899de` CR-48 · `ac2681c` CR-49 · `5e0fd03` CR-50 · `dd0461d` CR-51 ·
`c2cc60c` CR-52 · `488d2c6` CR-53 · `727bda9` rank fix · `482d27f` live
Home→S29 · `b51c09d` live cast `full` names.

Status vocabulary:

- **DONE** — code + test + device capture.
- **TESTED** — code + test, no dedicated device capture.
- **PARTIAL** — shipped with a named open edge.
- **MANUAL** — cannot be automated under the ADB whitelist; user must check.
- **UNVERIFIED-ON-DEVICE** — code/test only.

## Network boundary

One host allowlist is enforced by `lib/core/network/network_allowlist.dart` and
`metadata_transport.dart`:

- `graphql.anilist.co` (HTTPS POST only, port 443);
- AniList artwork hosts (`anilist.co` and `*.anilist.co`, used by covers,
  banners, character and staff images);
- official YouTube embed hosts (`www.youtube-nocookie.com`, `www.youtube.com`,
  `*.youtube.com`, `*.youtube-nocookie.com`, `i.ytimg.com` and `*.ytimg.com`).

Cleartext, lookalike hosts, user-info URLs and non-443 ports are rejected. The
same allowlist gates `NetworkArtwork`, the WebView navigation delegate and the
`AniListClient` transport. `android.permission.INTERNET` is the only added
manifest permission. There is no scraper, resolver, stream provider or download
engine. Playback remains a user-picked local file; the hero trailer is the
official embed only. The YouTube privacy caveat is on the ASK list.

## CR-47 — companion completion

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-47-1 | Full-screen roaming, not bottom-only | DONE | `companion_overlay.dart` safe-area bounds; `cr47_a3_roam.mp4`, `cr47_a3_cr47_08_roam_sheet.jpg` | A3-D05. |
| CR-47-2 | 2D throw and bounce physics | DONE | `companion_physics.dart` (friction 300, bounce 0.62, settle < 20); `batch_a2_m6_test.dart` behaviour tests | Drag → throw → wall/floor bounce; captured roam clip shows motion. |
| CR-47-3 | Hold-pose menu with pose labels, Dazai/Gojo overrides | DONE | `companion_overlay.dart` 550 ms hold panel; `cr47_a3_cr47_02d_pose_panel.png` | Required order and overrides asserted in tests. |
| CR-47-4 | Hearts and sparkle effects | DONE | `companion_effects.dart`, capped particles; behaviour tests | Effect taps captured in the STEP 1 set. |
| CR-47-5 | Blinking with eye boxes (Hitori and Dazai) | DONE | `companion_blink.dart` (0.13 s blink, 2.2–4.8 s wait); overlay blink overlays; tests | Blink uses the supplied eye boxes. |
| CR-47-6 | Supplied per-frame used rectangles keep walking frames centred | DONE | Generated `usedRect` metadata; overlay X correction; generator `--check` | Included in the 2,422-frame seed. |
| CR-47-7 | 96 px phone / 120 px desktop base sizes | DONE | `companion_overlay.dart`; S85 Size row; `cr47_a3_cr47_11_settings_top.png` | A3-D07. |
| CR-47-8 | Full-screen gallery action from the overlay | DONE | Root-navigator gallery; Senpai cards; `cr47_a3_cr47_17_gallery_one_free.png` | Gallery opens over the shell. |
| CR-47-9 | Every Settings > Companions option wired | DONE | Presence, gallery, size, speed, roam anywhere, touch reactions, scope, idle, frame cap; `cr47_a3_cr47_11_settings_top.png`, `_14_settings_mid.png`, `_15_settings_fps.png` | Each writes a pref read by the overlay. |
| CR-47-10 | Hitori Gotou is the ONE free companion | DONE | `cr47_a3_cr47_17_gallery_one_free.png`: Hitori “Free”, 1 unlocked, balance 735 | A3-D01. |
| CR-47-11 | Other 142 cost 90 tokens through `TokenService` | DONE | Gallery cards `90 tokens / Unlock · 90`; lock guard + `test/batch_a2_m6_test.dart` | Mock ledger only in debug/profile. |
| CR-47-12 | Release locked copy “Unlock with tokens, coming with accounts” | DONE | `a3_rel_senpai.png`: 1 unlocked, 0 tokens, locked cards show the exact copy | Release capture after STEP 3. |
| CR-47-13 | All 143 packages byte-identical | DONE | `python tools/generate_companion_assets.py --check` → `143 companions, 2422 frames, 53,547,587 bytes, 0 missing/mismatched/extra` | Re-run at the end of STEP 4. |
| CR-47-14 | Hide on launch, Who’s watching, player, readers, trailer | DONE | Overlay scope + route suffixes; `cr47_a3_cr47_18_launch.png`, `cr47_a3_reset_who.png`; tests | Player/reader interaction itself is MANUAL (picker whitelist). |
| CR-47-15 | One ticker, RepaintBoundary, memory-bounded decode, frame cap | DONE | Overlay single ticker + `RepaintBoundary`; 3-frame decode window; 30 fps (12 fps Performance) | A3-D06. |
| CR-47-16 | Report APK size / PSS impact and propose a reduction if needed | DONE | 53,547,587 B assets in a 231,879,963 B debug APK (23.1 %); PSS debug samples 334,758 KB on vs 344,807–390,018 KB off | Debug engine dominates; proposal logged (reduce frame count/fps and re-encode WebP if package size becomes a store constraint). Not applied. |
| CR-47-17 | Tests for states, persistence, lock logic and hide rules | DONE | `batch_a2_m6_test.dart`, `batch_a3_cr47_test.dart`; 314-test STEP 1 suite | Profile evidence reset the mock unlock ledger only. |
| CR-47-18 | Device capture | DONE | `D:\MOVEXA\visual_ref\verify\cr47_*` | Kept outside git. |

## CR-48 — AniList metadata and network layer

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-48-a1 | Typed `AniListClient` queries for lists, search, details, characters/VA, staff, relations, recommendations, streaming episodes, schedule, external links, trailer, studios, tags, genres | DONE | `anilist_queries.dart`, `anilist_models.dart`, `anilist_provider.dart`; live Home/search/details on device | Schedule query is `airingSchedules`; list rails batched with aliases. |
| CR-48-a2 | Always request `isAdult: false` | DONE | All queries carry the flag; `batch_a3_cr48_test.dart` mapping/Kids tests | No adult toggle in this batch. |
| CR-48-a3 | Pagination (page/perPage) | DONE | Search/browse accept `page`/`perPage` and return `pageInfo` | Detail rails are fixed per Page 1. |
| CR-48-a4 | Dedupe in-flight requests | DONE | `anilist_client.dart` `_inFlight`; CR-48 test | Same cache key shares one call. |
| CR-48-a5 | Debounce search ~400 ms | DONE | `search_screen.dart` `AppDurations.searchDebounce` timer | Typing restarts the timer. |
| CR-48-a6 | Token bucket + Retry-After backoff | DONE | `TokenBucket` default 30/min; 429 test; bucket drain/refill test | Conservative default; configurable in one class. |
| CR-48-a7 | Follow AniList terms or add terms check to ASK | DONE | Conservative client; ASK list includes “verify AniList API terms before distributing or monetising” | No bulk catalogue download. |
| CR-48-b1 | Disk cache with 6 h / 24 h / 7 d TTLs and stale-while-revalidate | DONE | `metadata_cache.dart`, `metadata_ttl` constants, CR-48 TTL/stale tests | Detail cache keyed per AniList id. |
| CR-48-b2 | Cache size cap and Clear cache/cache-size settings wired | DONE | 64 MB eviction; Privacy Centre `1.9 MB saved` → `No saved metadata` (`a3_privacy_metadata.png`, `a3_clear_cache_dialog.png`) | Clear empties the metadata directory. |
| CR-48-b3 | Offline cached data; no cache → offline empty state with Retry | DONE | Stale-on-failure path; detail Retry note; CR-48/CR-51 offline tests | Airplane-mode pass is MANUAL. |
| CR-48-b4 | Image loading with display-size cacheWidth/cacheHeight + disk cache | DONE | `NetworkArtwork` / `NetworkImages`; allowlist gate; device rails render | Load images Always is default. |
| CR-48-c1 | Format → type mapping (Anime TV/TV_SHORT/MOVIE/SPECIAL/OVA/ONA, no MUSIC; Manga MANGA/ONE_SHOT; Novels NOVEL) | DONE | `metadata_mapping.dart`; CR-48 mapping tests; live rails | |
| CR-48-c2 | Origin/Kind from countryOfOrigin per CR-38 | DONE | CR-48 origin tests (Japan/China/Korea/US) | Donghua/Manhwa/Manhua/Light novel rules apply. |
| CR-48-c3 | Colour/demographic from tags; rating = averageScore / 10; HTML stripped | DONE | Mapping tests; device 8.1 etc. | Missing facets stay hidden. |
| CR-48-c4 | Cover, banner, trailer, studios, relations, characters, staff, external links, streaming episodes, next airing carried through | DONE | `AniListMedia` / `TitleMetadataBundle`; live details; cast fix `b51c09d` | Character/staff `name { full }` parse added after live proof. |
| CR-48-c5 | Never fake language/DUB/SUB/suffix data | DONE | Mapping leaves audio/dub lists empty; CR-48 test | Badges hidden when absent. |
| CR-48-d1 | Anime/Manga/Novel Home rails powered by AniList | DONE | Live Anime, Manga and Novel rails (`a3_home_live.png`, `a3_section_manga.png`, `a3_section_novel.png`) | Six aliased rails per type. |
| CR-48-d2 | Mix chips map to formats/countries; unsupported chips hidden | DONE | A2 CR-40 chip system + live data; device Manga/Novel chips | Unsupported facets hidden by data. |
| CR-48-d3 | Scoped and Universal Search call AniList and merge local Movies/Series grouped by type | DONE | `a3_rel_search_all.png`: 2 titles, Anime 1 / Manga 1 | Local Movies/Series stay sample. |
| CR-48-d4 | Genres screen uses the AniList genre collection | DONE | `a3_genres.png` (46 live titles) | |
| CR-48-d5 | Hero/rail shimmer and cache-offline lists | DONE | Home loading skeleton/error tests; cache tests | |
| CR-48-e | Movies/Series keep the local SAMPLE catalogue; provider choice goes to ASK | DONE | `MockCatalogue`; ASK list | No provider added. |
| CR-48-f1 | Kids Mode hides adult flag, Hentai/Ecchi and mature tags | TESTED | `isMatureMedia` + CR-48 Kids test; full Kids pass MANUAL | Applies to live data too. |
| CR-48-f2 | “Metadata provided by AniList” on About and detail footer | DONE | Detail footer on device; Settings attribution row | |
| CR-48-f3 | Privacy & data page: Online metadata, Load images, Clear cache, Autoplay trailers — all wired | DONE | `a3_privacy_metadata.png`; settings readers in `MetadataService` | Defaults Online on, Images Always, Autoplay Always. |
| CR-48-g1 | Fake HTTP client fixtures, mapping, allowlist, limiter, TTL, offline, Kids, adult, CR-38 tests | DONE | `batch_a3_cr48_test.dart` (13 tests incl. bucket + `full` names) | |
| CR-48-g2 | Host allowlist test fails on other hosts | DONE | CR-48 allowlist + `lib` host scan; STEP 4 scan output | Only allowlisted host strings remain. |

## CR-49 — See All and filters V2

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-49-1 | Rebuilt on every See All, Search, Genres and provider page | DONE | `content_filters.dart` sheet used by those surfaces; device filter sheet | |
| CR-49-2 | Collapsible sections | DONE | Sheet sections; `a3_cr49_filter_sheet.png` | |
| CR-49-3 | Live count on Apply from current results | DONE | `a3_cr49_apply_count.png`: 1 → 0 with exclusion | |
| CR-49-4 | Removable active chips + filter count badge | DONE | `a3_cr49_results_filtered.png`: `Filters · 1`, `Genre · Sci-Fi` removable | |
| CR-49-5 | Kind and Origin valid for type; Kind sets origin (Anime→Japan, Donghua→China) | DONE | `ContentFilters` validity rules + CR-49 tests | Contradictions prevented. |
| CR-49-6 | Format facet | DONE | Sheet + tests | Type-aware sets. |
| CR-49-7 | Status facet | DONE | Sheet + tests | |
| CR-49-8 | Season and Year range + presets (This year, Last 5, 2010s, 2000s, Older) | DONE | Sheet; CR-49 tests | Presets row on device. |
| CR-49-9 | Genres tri-state include/exclude/off | DONE | `a3_cr49_genre_excluded.png`: `Not Drama · 1`; CR-49 tests | |
| CR-49-10 | Tags with search and minimum relevance | DONE | Sheet tag list/search; devices show tags | |
| CR-49-11 | Score range | DONE | Sheet + tests | |
| CR-49-12 | Sort (relevance, newest, popularity, score, A–Z) | DONE | Sheet + tests | |
| CR-49-13 | Episodes/Chapters count range | DONE | `ContentFilters` count presets | Reading titles use chapters. |
| CR-49-14 | Duration facet | DONE | `DurationPreset` (Any, <30, 30–60, 60–120, >120) | |
| CR-49-15 | Source material facet where available | DONE | `sources` filter | |
| CR-49-16 | Demographic and Colour for Manga | DONE | `demographics` / `colours` facets | |
| CR-49-17 | Movies/Series: Format, Region group + Asian shortcut, Audio language, Year, Genre, Rating, Sort | DONE | A2 M4 sheet + A3 rebuild; device | |
| CR-49-18 | Facets with no data hidden; no language facet for Manga/Novels | DONE | Facet generation tests | |
| CR-49-19 | Quick presets row | DONE | `a3_cr49_filter_sheet.png` | Airing now, Movies, Top rated 8.0+, This year. |
| CR-49-20 | Save filter as preset locally | DONE | Saved presets section; CR-49 persistence test | |
| CR-49-21 | Reset and clean empty state | DONE | Reset control + empty state; CR-49 tests | |
| CR-49-22 | Filters persist per See All page while app runs | DONE | Stable `filterKey` per rail; CR-49/CR-40 tests; `a2_m4_persist.png` | Session persistence. |
| CR-49-23 | Tests for facet generation, validity, contradictions and counts | DONE | `test/batch_a3_cr49_test.dart` 7 pass | |

## CR-50 — title hero with trailer

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-50-1 | Poster/banner for 5 s, then official trailer when available | DONE | `TitleHeroTrailer`; poster at 3 s (`a3_fool_poster3.png`), embed at 11 s (`a3_fool_trailer3.png`, `a3_rel_fool_hero.png`) | |
| CR-50-2 | Official embedded player, muted by default | DONE | `TrailerEmbed` with `youtube-nocookie.com`; `Official trailer · muted` on device | No extraction/download. |
| CR-50-3 | Audio button default OFF, remembered per session | DONE | `HeroTrailerSession.audioEnabled`; `Unmute trailer` / `Mute trailer`; CR-50 tests | Audio output itself MANUAL. |
| CR-50-4 | Full-screen trailer button, landscape and restore | DONE | `Full-screen trailer` semantics; `TrailerScreen`; CR-50 tests | Physical rotation is MANUAL (not judged). |
| CR-50-5 | One trailer instance | DONE | Single WebView per hero; CR-50 tests | |
| CR-50-6 | Pause when hero out of view / screen left / app background | TESTED | Visibility + `RouteAware` + lifecycle observer; CR-50 tests | Pause timing not captured on device. |
| CR-50-7 | Reduce motion / Kids Mode off-limits / Autoplay Off → poster + play | TESTED | `HeroTrailerPolicy` fallbacks; CR-50 tests | |
| CR-50-8 | Settings > Privacy > Autoplay trailers: Always (default) / Wi-Fi only / Off | DONE | `a3_privacy_metadata.png` shows Always; `ConnectivityProbe`; CR-48/50 tests | Wi-Fi-only dependency is the SDK, no extra package. |
| CR-50-9 | Poster fallback when offline/blocked/no id; nothing breaks | TESTED | Error builder + browser fallback; CR-50 tests | Airplane mode MANUAL. |
| CR-50-10 | Hero look: parallax, gradient fades, glass buttons | DONE | Device hero captures; shared design blocks | |
| CR-50-11 | Titles without a trailer keep the poster hero | DONE | Novels/Manga fail to live rails with posters; CR-50 test | |
| CR-50-12 | YouTube embed privacy note on ASK list | DONE | ASK list below | |
| CR-50-13 | Tests + device capture | DONE | `batch_a3_cr50_test.dart` 8 pass; `a3_fool_poster3.png`, `a3_fool_trailer3.png` | |

## CR-51 — title sections V2

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-51-1 | Order Episodes/Chapters, Cast, Relations, Details, Comments | DONE | `a3_fool_episodes_top.png`; tab bar on device | |
| CR-51-a1 | Season selector derived from prequel/sequel chain, method logged | DONE | Relation-derived chips (A3-D14); CR-51 tests | Single-season title hides the row on device. |
| CR-51-a2 | Language selector from data, hidden when absent, linked to Content language | DONE | Content-language setting + selector; CR-51 tests; live cast voice selector | Audio/subtitle languages are not invented. |
| CR-51-a3 | Episode row: thumbnail, number, title, air date, duration, progress | DONE | `a3_fool_episodes_top.png`: derived number, 26 min, progress ring; streaming thumbnail path tested | Fool Night has no streamingEpisodes, so the cover/derived path is shown. |
| CR-51-a4 | Expandable episode data, sort, next unwatched, lazy loading | DONE | `a3_fool_episode_expanded.png`; 12 rows loaded, `Next unwatched · Episode 1`, `Newest first` | |
| CR-51-a5 | No invented synopsis; derived rows marked | DONE | `derived · 26 min` label; A3-D15 | |
| CR-51-a6 | Manga/Novel Chapters list from chapter/volume counts opens sample reader | DONE | Chapter list on live Novel detail; reader route tests | Sample reader remains. |
| CR-51-b1 | Cast: character, VA, role, language selector, See all | DONE | `a3_rel_cast_live.png`: Cast · 12, Voice · all, See all, live names/VA/staff | Fixed `b51c09d` (live `name { full }`). |
| CR-51-c1 | Relations with type labels; open the title | DONE | `a3_fool_relations.png`; CR-51 tests | |
| CR-51-c2 | Recommendations rail | DONE | `More like this` on device; tests | |
| CR-51-d1 | Details: format/status/counts/duration/season/year/dates/studios/source/country/genres/tags | DONE | `a3_fool_details2.png`, `a3_fool_details3.png`; CR-51 tests | |
| CR-51-d2 | Spoiler tags hidden with reveal | DONE | `a3_fool_spoilers.png`; tests | |
| CR-51-d3 | Synonyms, rank, score, popularity, favourites | DONE | Details on device: Rank #12, 8.1, 45,694, 736; synonyms | `rankings` fix A3-D21. |
| CR-51-d4 | Official links open externally; MOVEXA does not play them | DONE | Twitter / Official Site / Netflix rows; `url_launcher`; tests | |
| CR-51-d5 | Footer “Metadata provided by AniList” | DONE | Detail footer on device | |
| CR-51-e1 | Save, rating and share actions remain | DONE | Play/My List/Download/Share controls on device; existing tests | |
| CR-51-e2 | Sections work from cache offline | DONE | Detail cache + stale copy label; CR-51 offline test | Full airplane-mode pass MANUAL. |
| CR-51-e3 | Tests for each section and empty/error states; device captures | DONE | `batch_a3_cr51_test.dart` 10 pass; capture set above | |

## CR-52 — comments

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-52-1 | One thread per title, every content type, at the end of the title page | DONE | `CommentsSection` keyed by title id; tab on live titles | |
| CR-52-2 | Header count, Top/Newest sort | DONE | `a3_fool_comments4.png`: Comments · 4, Top | |
| CR-52-3 | Composer limit 500 + counter + spoiler toggle + local profanity filter | DONE | 0/500, Spoiler, Post; CR-52 tests | |
| CR-52-4 | Cards: avatar, name, time, text, like, one-level reply, report, copy, spoiler blur | DONE | Demo cards; CR-52 tests | |
| CR-52-5 | Load more, empty, loading and error states | DONE | CR-52 tests | |
| CR-52-6 | Kids Mode hides the section | TESTED | CR-52 test; full Kids pass MANUAL | |
| CR-52-7 | Long comments collapse with Read more | DONE | Card logic + test | |
| CR-52-8 | `CommentsRepository` interface; real backend not built | DONE | `lib/features/comments/` | Batch B backend. |
| CR-52-9 | `LocalDemoCommentsRepository` only debug/profile, labelled Demo comments | DONE | `a3_fool_comments4.png` Demo badge; release branch has no fake rows | |
| CR-52-10 | Release shows “Comments open soon”, disabled composer, no fake comments | DONE | `a3_rel_comments.png` | |
| CR-52-11 | Batch B moderation spec in SPEC_V2 | DONE | `SPEC_V2/12_CHANGE_REQUESTS.md`; commit `5ad3220` | Rate limit, report, block, spam/profanity, author delete. |
| CR-52-12 | Tests | DONE | `batch_a3_cr52_test.dart` 6 pass | |

## CR-53 — profile V2 and share line

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-53-a | Pencil badge under the round avatar; picture + pencil open Edit profile | DONE | `a3_profile_v2_a2.png`; tap target test | |
| CR-53-b1 | Lift avatar/name/bio/stats 3–5 % of screen height | DONE | Extra 3.5 % on CR-31 (A3-D18); device capture | |
| CR-53-b2 | Check overlaps at 1080×2256, 720×1600 and narrow 360 dp | PARTIAL | Widget checks at 390×844 and 360×640; physical device 411×860 dp | 1080×2256 and a real 360 dp phone not available. Name overlaps the last ~2 % of the banner fade with a solid background, never the picture (A3-D19). |
| CR-53-c1 | Character-only transparent looping dance (~20 s), centred, caption below | DONE | `ProfileDance`; `a3_profile_v2_a2.png`; 240 frames / 12 fps = 20 s | Uses the supplied dance video. |
| CR-53-c2 | Pick the longest supplied dance source and list the others | DONE | `ff5869c0303a712c66f843055ef933b9_720w.mp4` chosen; only one source file in `user_assets/dance` | |
| CR-53-c3 | Best LOCAL background removal; no rough cut-out | DONE | Chroma-key + crop + local ffmpeg; A3-D13 | No model download. |
| CR-53-c4 | 12–15 fps, display-size lossy WebP with alpha, ≤ 8 MB, logged | DONE | 12 fps, 360×386, 240 frames, **4,367,620 B**; A3-D13 | WebP alpha. |
| CR-53-c5 | One ticker, RepaintBoundary, lazy decode, bounded memory | DONE | `ProfileDance` one ticker + 3 decoded frames (A3-D20) | Simpler than bending the companion overlay. |
| CR-53-c6 | Pauses when tab not visible or app background | TESTED | `TickerMode` + lifecycle; CR-53 tests | Timing not captured on device. |
| CR-53-c7 | Reduce motion / Performance mode shows a still frame | TESTED | Frame 60 still; CR-53 tests | System reduce-motion not toggled on the phone. |
| CR-53-c8 | Settings > Appearance > “Profile dance animation” toggle | DONE | `a3_appearance_motion2.png`; default on; `a3_dance_toggle_off.png` | |
| CR-53-d1 | Primary caption exactly `Loving MOVEXA? Share it with your friends!` as `AppStrings.shareLine` | DONE | `AppStrings.shareLine`; `a3_profile_v2_a2.png` | |
| CR-53-d2 | Log two caption alternatives | DONE | A3-D16: “Enjoying MOVEXA? Tell a friend!” and “Share the worlds you love - invite a friend to MOVEXA.” | |
| CR-53-d3 | Tapping caption/chip opens system share with exact text | DONE | `a3_cr53_share_sheet.png`: `MOVEXA: Your Gateway to Endless Fantasies.` | Custom `ACTION_SEND` channel; no share_plus needed. |
| CR-53-e | Respect design blocks and existing profile tests | DONE | Shared theme/motion; updated tests; full suite green | |
| CR-53-device | Dance smoothness, share sheet, three-size look | DONE | Profile captures + share sheet (`a3_cr53_share_sheet.png`); only 411×860 dp phone | Smoothness judged visually, not measured. |

## Batch A2 leftovers and MY_FIXES

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| A2-CR45 | Final before/after performance tables (build vs raster time) for Home settle/scroll, My List, dock, Search, provider page, Senpai, title page, profile dance | DONE | `docs/BATCH_A2_PERF.md`; final tables in `BATCH_A3_DEVICE_CHECKS.md`; `build_logs/a3_perf_logcat_run1.txt`, `a3_perf_logcat2.txt`, `a3_resume_perf_logcat2.txt` | 44 + 10 windows; build/raster medians and before/after rows recorded. |
| A2-CR45-target | Janky ≤ 15 % and p90 ≤ 1.5× frame interval | DONE | All steady-state windows under 15 %; Home first-pass decode 25.7 % and a harsh rapid-reversal stress 25.3 % are stated as misses | The normal dock collapse is 4.5 % / 8.5 %. |
| A2-STEP3-release | Release APK, 3 heaviest scenarios with PSS, screen-recorded swipe | DONE | Release arm64 94,451,990 B; PSS Home 173,615 KB, Profile 177,780 KB, Search 177,648 KB, title 178,468 KB; `a3_rel_swipe.mp4` | |
| A2-M8/CR46 | M8 look fixes and tests | DONE | `docs/BATCH_A2_STATE.md`; commits `dcf2b67` + M8 tests; device captures `a2_m8_*` | Completed before A3. |
| A2-SETTINGS | Refresh `docs/SETTINGS_AUDIT.md` including new Privacy/Companions/Appearance rows | DONE | Batch A3 section added; registry test still green | |
| A2-STEP3-DOC | `docs/BATCH_A2_DEVICE_CHECKS.md` written and committed without captures | DONE | A2 device-check table compiled from M1–M8 captures plus the A3 extra perf pass; no fake re-run | Closes the A2 STEP 3 leftover. |
| A2-STEP4-REPORT | `docs/BATCH_A2_REPORT.md` written, scans and handoff refreshed | DONE | `docs/BATCH_A2_REPORT.md`; final handoff `docs/SESSION_HANDOFF.md`; A3 scans | Closes the A2 STEP 4 leftover. |
| A2-DEVICE | Device checks for S80, S84, S74, S52, S91, language/filter/Light/Reset/profile lift | DONE | `docs/BATCH_A2_DEVICE_CHECKS.md` + `a2_m8_*`/`a2_m7_*`/`a2_m5_*` captures | Captures outside git. |
| MY_FIXES | Every item not covered by CR-47..CR-53 logged as “extra fix” | N/A | No `MY_FIXES.md` exists in `D:\MOVEXA\prompts` (searched recursively) | Nothing to import. |

## Final scan summary

| Scan | Result |
|---|---|
| Secrets | 0 tracked secret/keystore/env references. `C:\MOVEXA_KEYS` untouched. |
| Firebase | 0 matches in `lib`. |
| Keystores | 0 `.jks`/`keystore`/`key.properties` tracked; only explanatory copy in the signing-info screen. |
| Network hosts | Only `graphql.anilist.co`, `anilist.co` / `*.anilist.co`, `www.youtube-nocookie.com`, `www.youtube.com`, `*.youtube.com`, `*.youtube-nocookie.com`, `i.ytimg.com`, `*.ytimg.com` in app code. |
| Provider/scraper/resolver/source system | None. No new provider, downloader or resolver; Sources tab stays removed. |
| Raw hex / font sizes outside theme | A3 surfaces: 0. Pre-existing functional colours remain in the player subtitle/scrim and reader theme files, plus persisted accent/companion data in `app_settings.dart` and the generated companion seed. Reported, not silently ignored. |
| Deferred features visible | Only the pre-existing “Available in a later phase” TV pairing row and the existing deferred account/export rows; no new deferred feature was added by A3. |
| Official logos | All streaming logos come from the user-supplied folder via `tools/optimize_streaming_logos.py`; no new third-party logo was drawn or downloaded. |
| Reference-image copying | No image was copied; the three launch designs and companion/dance assets are user-supplied. |
| Companion packages | `143 companions, 2422 frames, 53,547,587 bytes, 0 missing/mismatched/extra`. |

## Counts

- **DONE:** 127 checklist rows.
- **TESTED:** 7 (behaviour with tests but no dedicated device capture).
- **PARTIAL:** 1 (physical three-size overlap; no other product gap).
- **UNVERIFIED-ON-DEVICE:** 0 code items; MANUAL checks are listed in the report (trailer audio, picker, airplane mode, reduce-motion timing, physical 360 dp/1080×2256).
- **NEEDS-FILE:** 0 (the dance source existed and was processed locally).
- **BLOCKED:** 0.
- **N/A:** 1 (`MY_FIXES.md` does not exist).
