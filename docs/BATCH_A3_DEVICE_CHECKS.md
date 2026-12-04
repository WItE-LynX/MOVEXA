# Batch A3 — device checks

**Date:** 4 December 2026
**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px,
280 dpi (≈411 × 860 dp), 60 Hz, `/data` 3.1 GB free.
**Builds:**
- profile evidence build `build\app\outputs\flutter-apk\app-profile.apk`,
  **175,687,258 B**, SHA-256
  `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05`
  (contains `MOVEXA_FRAMES`, demo comments and debug tokens);
- release arm64 build recorded in the table below.
**Install:** `adb install -r -d <apk>`; data preserved between profile and release
(the package id is `com.lynxd.movexa`).
**Captures:** `build_logs\a3_*.png` / `_ui.xml`; final copies are placed in
`D:\MOVEXA\visual_ref\verify\`. Captures and `build_logs\` are not committed.

## Evidence index

| Capture | Shows |
|---|---|
| `a3_home_live.png` / `a3_section_anime.png` | live AniList Home hero and Trending rail |
| `a3_section_manga.png` | live Manga section (`One Piece 9.1`, `The Extra's Academy Survival Guide 8.2`) |
| `a3_section_novel.png` | live Novel section (`Re:ZERO 8.8`, `Mushoku Tensei 8.5`, `86 8.8`) |
| `a3_search_fool_results2.png` | live search result `Fool Night · Anime 2026 · ONA · 8.1` |
| `a3_fool_poster3.png` | title hero poster before the 5 s trailer delay |
| `a3_fool_trailer3.png` | official YouTube embed playing, `Official trailer · muted`, mute + full-screen buttons |
| `a3_fool_episodes_top.png` | Episodes/Cast/Relations/Details/Comments tabs, derived numbering, sort, Next unwatched |
| `a3_fool_episode_expanded.png` | expanded episode row (derived number, 26 min, local-player note) |
| `a3_fool_cast.png` | Cast tab before the metadata-cache refresh (local sample) |
| `a3_fool_relations.png` | Relations tab, one relation, More like this |
| `a3_fool_details2.png`, `a3_fool_details3.png` | Rank #12, score 8.1, popularity 45,694, favourites 736, synonyms, cached copy |
| `a3_fool_spoilers.png` | revealed spoiler tags |
| `a3_fool_comments4.png` | profile-only demo comments, Demo badge, composer, 4 comments |
| `a3_cr49_filter_sheet.png` | CR-49 V2 sheet: presets, counts, facets, Save current |
| `a3_cr49_genre_excluded.png` | tri-state genre in excluded state (`Not Drama · 1`) |
| `a3_cr49_apply_count.png` | live Apply count drops to 0 with the exclusion |
| `a3_cr49_results_filtered.png` | applied `Genre · Sci-Fi` chip and 1 title |
| `a3_privacy_metadata.png` | Online metadata, Load images Always, Autoplay trailers Always, cache 1.9 MB |
| `a3_profile_v2_a2.png` / `a3_profile_v2_b2.png` | profile V2: pencil badge, lift, dance, share line |
| `a3_cr53_share_sheet.png` | system share sheet with `MOVEXA: Your Gateway to Endless Fantasies.` |
| `a3_appearance_motion2.png` | Settings > Appearance > `Profile dance animation` |
| `a3_dance_toggle_off.png` | profile dance setting switched off |
| `a3_genres.png` | Genres grid with live AniList counts (46 titles) |
| `a3_rel_home.png` | release Home on the live Novel rail |
| `a3_rel_hero_detail.png` | release Home hero → S29 with live metadata (placeholder fix) |
| `a3_rel_search_all.png` | release Universal Search grouped Anime / Manga |
| `a3_rel_fool_hero.png` | release Fool Night hero with the official muted trailer |
| `a3_rel_comments.png` | release `Comments open soon` state |
| `a3_rel_senpai.png` | release Senpai gallery: 1 unlocked, locked copy for the other 142 |
| `a3_rel_swipe.mp4` | release Home swipe recording (9 s) |

## Measured checks

| Check | Status | Evidence / measurement |
|---|---|---|
| CR-47 one free companion | DONE | Profile build gallery: 143 cards, Hitori “Free”, the other 142 “90 tokens / Unlock · 90”; 735-token mock balance. STEP 1 captures under `cr47_*`. |
| CR-47 release locked copy | DONE | Release gallery: `1 unlocked`, `0` tokens, locked cards read `90 tokens · … · Unlock with tokens, coming with accounts` (`a3_rel_senpai.png`). |
| CR-48 live Home rails | DONE | Anime, Manga and Novel sections render live AniList titles, scores and artwork. |
| CR-48 live search | DONE | “fool night” returns the AniList result; details load real data. |
| CR-48 Home → detail navigation | FIXED THIS STEP | A live AniList title is not in the local catalogue, so the old Home handler pushed the S29 route placeholder. The handler now builds a synthetic `CatalogueEntry` from the mapped title. Release re-check below. |
| CR-48 metadata fields | DONE | Fool Night details: score 8.1, popularity 45,694, favourites 736, Best rank #12, synonyms, 4 spoiler tags, official Twitter/site/Netflix links. |
| CR-48 cache and privacy | DONE | Privacy Centre reports “Clear metadata cache · 1.9 MB saved”; after clearing, “No saved metadata”; “No account, analytics or local library data is sent”. |
| CR-48 Kids Mode | TESTED | Metadata mapping drops adult titles; Kids Mode toggle is present in Privacy Centre. Full Kids Home pass is MANUAL. |
| CR-49 V2 sheet | DONE | Quick presets, facet counts, tags, length/duration/rating/sort, saved presets, Reset and live Apply count. |
| CR-49 tri-state and count | DONE | Tapping Drama twice produced `Not Drama · 1`; Apply count changed 1 → 0; Reset + Sci-Fi filter applied as `Filters · 1 / Genre · Sci-Fi`. |
| CR-49 persistence | TESTED | `batch_a3_cr49_test.dart` 7 pass; device persistence not re-run after force-stop. |
| CR-50 hero trailer | DONE | Poster held at 3 s; muted official embed playing at 11 s with `Unmute trailer` and `Full-screen trailer` semantics; wrapper shows `Official trailer · muted`. |
| CR-50 policy fallbacks | TESTED + PARTIAL | Autoplay default Always is visible in Privacy Centre. Reduce motion / Off / invalid id covered by `batch_a3_cr50_test.dart`; the actual pause on tab/app leave was not captured. |
| CR-51 sections order | DONE | Episodes, Cast, Relations, Details, Comments in that order, with sticky tab bar. |
| CR-51 episodes | DONE | 12 derived rows, 26 min, `Newest first`, `Next unwatched · Episode 1`, expandable row, `12 Episodes · all loaded`. streamingEpisodes thumbnails/titles not present for this title (derived path used, A3-D15). |
| CR-51 cast | FIXED, RE-CHECK | Live rows were dropped because AniList sends `name { full }`; the parser now accepts `full` (`b51c09d`, new CR-48 parser test). Release re-check after the rebuilt APK is installed. |
| CR-51 relations/details | DONE | `Relations · 1`; details rank/score/popularity/favourites/synonyms/spoilers/official links/cached copy all visible. |
| CR-52 comments (profile) | DONE | `Comments · 4`, `Demo comments` badge, composer 0/500, Spoiler toggle, Top/Newest sort, 4 cards. |
| CR-52 comments (release) | DONE | `a3_rel_comments.png`: `Comments open soon…`, no composer, no fake rows. |
| CR-53 profile V2 | DONE | Pencil badge under the avatar; avatar/name/bio/stats lifted; banner picture/height/fade unchanged; dance visible; share line `Loving MOVEXA? Share it with your friends!` |
| CR-53 share | DONE | Share sheet text `MOVEXA: Your Gateway to Endless Fantasies.` |
| CR-53 dance setting | DONE | Settings > Appearance > `Profile dance animation` switch, default on; switched off during the pass. |
| CR-53 reduce-motion behaviour | TESTED | Still-frame / pause logic covered by `batch_a3_cr53_test.dart`; system reduce-motion not toggled on the phone. |
| CR-53 three-size overlap | PARTIAL | 390 × 844 widget assertions pass; physical device is 411 × 860 dp. The name overlaps the last ~2 % of the banner fade with a solid background, never the picture (A3-D19). |

## Performance (profile build, `MOVEXA_FRAMES`, 60 Hz, budget 16.67 ms)

Window medians across the captured 5 s windows; full lines in
`build_logs\a3_perf_logcat_run1.txt` and `a3_perf_logcat2.txt`.

| Scenario | Windows | Frames | Total p90 median / max (ms) | Janky median / max | Worst (ms) | PSS |
|---|---:|---:|---:|---:|---:|---:|
| Home (`tab-home`) | 9 | 2,459 | 14.16 / 26.56 | 3.3 % / 25.7 % | 141.04 | 176,227 KB |
| My List (`tab-myList`) | 6 | 1,452 | 13.93 / 14.87 | 3.6 % / 6.3 % | 62.07 | — |
| Search (`s05Search`) | 19 | 5,444 | 9.85 / 14.67 | 0.0 % / 6.3 % | 111.82 | 175,454 KB |
| Title detail (`s29`) | 2 | 431 | 14.43 / 16.79 | 5.2 % / 10.5 % | 191.67 | 190,909 KB |
| Profile + dance (`tab-profile`) | 4 | 948 | 15.09 / 15.58 | 2.8 % / 4.0 % | 46.00 | 212,527 KB |
| Shell / route transitions | 4 | 943 | 11.62 / 13.23 | 1.3 % / 5.9 % | 72.87 | — |

The first Home window after launch carries the feed/image decode spike (25.7 %
janky, 141 ms worst); steady-state Home windows are 2.9–7.3 %. The title-detail
191 ms worst frame is the first AniList/artwork layout after opening the screen.
These are recorded as observations, not thresholds.

## MANUAL / not captured

- Trailer audio output, YouTube playback quality and offline/airplane fallback.
- Local file picker and playback (whitelist forbids operating the picker).
- Reduce-motion system switch and app-background pause timing.
- Three-size physical profile layout (only 411 × 860 dp available).
- Kids Mode end-to-end Home/content pass.

## Release pass

Arm64 release APK installed over the profile build; app data preserved.

| Check | Status | Evidence |
|---|---|---|
| Release install and build | DONE | `app-arm64-v8a-release.apk` installed; package `com.lynxd.movexa`; release has no mock token badge and no demo comments. Exact bytes/SHA-256 in `BATCH_A3_REPORT.md`. |
| Release Home rails | DONE | `a3_rel_home.png`: live Novel rail (Re:ZERO 8.8, Mushoku Tensei 8.5, 86 8.8); no MOVEXA_FRAMES recorder. |
| Home → live title detail | DONE | `a3_rel_hero_detail.png`: tapping the live Home hero opened S29 with AniList metadata (not the route placeholder). Fix commit `482d27f`. |
| Universal search in release | DONE | `a3_rel_search_all.png`: `2 titles` grouped Anime 1 / Manga 1. |
| Hero trailer in release | DONE | `a3_rel_fool_hero.png`: live Fool Night detail, `Official trailer · muted`, `Unmute trailer`, `Full-screen trailer`. |
| Live Cast after cache clear | FIXED, RE-CHECK PENDING | First release open still showed `Cast · local sample`. Root cause: AniList character/staff names arrive as `name { full }` and `AniListTitleNames` parsed only romaji/english/native, so every live row was dropped. Fixed in `b51c09d` (`full` is now parsed) with a parser test; release rebuild and device re-check recorded below after install. |
| Comments `open soon` | DONE | `a3_rel_comments.png`: `Comments open soon. Sign in when accounts arrive to join the conversation.` No composer and no fake rows. |
| Locked companion copy | DONE | `a3_rel_senpai.png`: 143 companions, `1 unlocked`, `0` tokens, cards read `90 tokens · … · Unlock with tokens, coming with accounts`. |
| Release PSS | DONE | Home 173,615 KB · Profile + dance 177,780 KB · Search 177,648 KB · title detail 178,468 KB (`TOTAL PSS` from `dumpsys meminfo`). |
| Screen-recorded swipe | DONE | `build_logs\a3_rel_swipe.mp4`, 3,328,150 B, 9 s Home scroll up/down. Captures stay outside git. |

The cast re-check after the `b51c09d` rebuild is recorded in the table above
when it follows; the release PSS numbers above were taken before that rebuild
(code change is a name parser only and does not add rendering work).
