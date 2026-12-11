# Owner requirement checklist — 11 Dec 2026

This file is the completion audit for the owner's 18-point list, broken into 20
concrete checks. Every item was checked against the current code, not against an
older worklog. Status:

- **Done** — implemented and covered by automated tests.
- **Done · device re-check** — implemented and covered by tests; the visual or
  hardware pass is listed in the remaining section.
- **Blocked** — needs the phone to be connected.

## 1. Back: popup, then exit

**Done.** `RootShell` keeps `canPop: false` and arms a two-second exit window.
The first back now inserts a floating glass popup (OverlayEntry, key
`exit-confirm-popup`) with the text “Press back again to exit”; the second back
calls `SystemNavigator.pop()`. The popup never intercepts touch input and
removes itself after two seconds. Back still pops pushed routes and returns to
Home from another dock tab first.

- `lib/core/navigation/root_shell.dart`
- `test/exit_confirmation_test.dart`

## 2. Hero View Details pill is small again

**Done.** The stadium pill is 34 dp tall with a 112 dp minimum, and the label
hugs its text instead of stretching across the hero. This is the owner-requested
smaller size (the old kit value was 38 / 123).

- `lib/core/theme/app_theme.dart` (`heroButtonHeight`, `heroButtonMinWidth`)
- `lib/features/home/widgets/hero_carousel.dart`
- `test/home_screen_test.dart`

## 3. Original KDrama / CDrama rows in the middle, name-wise

**Done.** Both rails sit directly after `Trending TV Series` in the Movies &
Series catalogue, are loaded A–Z by title, and a saved pre-Original nine-row
order is migrated so the two rows are inserted in the middle instead of being
appended at the bottom.

- `lib/core/content/rail_catalogue.dart`
- `lib/core/settings/app_settings.dart`
- `lib/features/metadata/data/tmdb_provider.dart`
- `test/settings_controller_test.dart`, `test/tmdb_fix_test.dart`

## 4. One universal glass effect for all four navigation buttons

**Done.** The dock pill, round switcher button, four-section switcher and My List
read one `AppShapes.glassTint` / `settings.glassTintColor`; no content type
overrides the tint, so Movies & Series, Anime, Manga and Novels look the same.

- `lib/core/theme/app_theme.dart` (`glassTint`, `dockGlassTint`)
- `lib/core/ui/shell_dock.dart`
- `lib/features/settings/appearance_screen.dart`

## 5. Schedule is content-type specific; no anime in Movies & Series

**Done.** `_loadLive()` only contacts AniList when the current type is Anime.
Movies & Series, Manga and Novels use their own local release calendar, and the
mock-release list is filtered by `ContentType`, so anime airings cannot leak
into the Movies & Series schedule.

- `lib/features/discovery/schedule_screen.dart`
- `test/batch_a2_m7_test.dart`, `test/phase4_m2_test.dart`

## 6. Every launch opens Movies & Series

**Done.** Startup no longer restores whatever section was open at shutdown.
`app.startupType` defaults to Movies & Series; only an explicit App-preferences
choice of Anime/Manga/Novels changes the launch type.

- `lib/core/settings/app_settings.dart`
- `test/settings_controller_test.dart`

## 7. Installed source hold → pin / unpin

**Done.** Long-pressing an installed source toggles its pin (the pin icon and
the “Pinned only” filter are also available). Pins persist in `SourceLibrary`.

- `lib/features/sources/sources_screen.dart`
- `lib/features/sources/source_library.dart`

## 8. Source tap → source section with search, posters and `...` settings

**Done.** Tapping an installed source opens `SourceBrowseScreen`: search at the
top, a poster/title grid, and a `...` menu with source settings (plugin
settings, reset, open web, pin, uninstall). Play and download both work from
this section.

- `lib/features/sources/source_browse_screen.dart`
- `lib/features/sources/ecosystem_sources_screen.dart`

## 9. Advanced Downloads screen

**Done.** Four sections (Movies & Series, Anime, Manga, Novels), live progress
rows, and completed downloads grouped into one title folder with its poster.
Each episode row shows the episode's own source artwork when it exists (the
folder poster otherwise), plus episode name, quality/language/provider/size,
with the green completed tick at the trailing edge. DASH downloads show real MB
received and estimated time left.

- `lib/features/library/downloads_screen.dart`
- `lib/features/downloads/download_service.dart`
- `test/download_recovery_test.dart`, `test/dash_download_test.dart`

## 10. Detail: downloaded tick + tap to play

**Done.** A completed download for the current episode shows a green
`detail-unit-N-downloaded` tick on the episode card. Tapping the card (or the
tick row) prefers the local completed file; DASH folders go through the local
loopback server, MP4/TS open directly.

- `lib/features/detail/title_detail_screen.dart`
- `lib/features/downloads/download_playback.dart`
- `lib/features/downloads/local_dash_server.dart`

## 11. Session menu left, language menu right

**Done.** The episode header is one row: `Session` dropdown on the left
(`Session 1`, `Session 2`, … from AniList relations or TMDB seasons) and the
`Language` / `Translation` dropdown on the right (`Original`, English, Hindi,
and every language the title/source actually reported). Both use the compact
`_MenuPill` dropdown.

- `lib/features/detail/title_detail_screen.dart`
- `test/batch_a3_cr51_test.dart`

## 12. Hindi selection stays Hindi for every episode and next episode

**Done.** Choosing a language writes `detail.audio.<titleId>` immediately; the
episode cards and details update to the selected language, `_playMatchedSource`
reads that pinned choice for every episode, and the player's next-episode
callback re-enters the same path. `Original` is stored explicitly, so it never
silently falls back to a default dub; only a manual change replaces the pinned
choice.

- `lib/features/detail/title_detail_screen.dart`
- `lib/features/player/playback_source.dart`
- `test/playback_source_test.dart`

## 13. Provider name and extra metadata removed below the hero

**Done.** Below the trailer hero the page now starts with the colourful title
art, then type/rating/genre pills, Play and Download. The old provider/quality
line was removed; the source-match line is the resolver's actual match control
(pick source / Wrong title?), not provider metadata.

- `lib/features/detail/title_detail_screen.dart`

## 14. Trailer hero carries the Home-style colourful art title

**Done.** The detail page renders `_DetailTitleArt` below the trailer hero:
TMDB title logo when available, otherwise the same gradient (violet → amber →
pink) text treatment used by Home. Key: `detail-title-art` / `detail-title-logo`.

- `lib/features/detail/title_detail_screen.dart`

## 15. Wrong title? lists every installed source

**Done.** `SourceAutoResolver.wrongTitleCandidates()` returns every enabled,
runnable extension for the content kind (CloudStream and Mihon), bypassing the
Auto Resolve priority cap. The correction sheet searches the chosen source and
pins the result the viewer picks.

- `lib/features/sources/source_auto_resolve.dart`
- `lib/features/sources/wrong_title_sheet.dart`
- `test/source_capability_test.dart`

## 16. Advanced resolver / source detector / content detector

**Done.** Auto Resolve normalises metadata and extension titles (English,
romaji, native, synonyms, year and alternative titles), ranks every installed
source by observed capabilities, falls back through mirrors, and records what a
source actually returned. A clean-room `CloudflareKiller` with WebView cookie
exchange is wired for `.cs3` extensions; the Mihon host exposes search, popular,
media and page APIs. The resolver only presents a match when the extension
returns a real media/episode list.

- `lib/features/sources/source_auto_resolve.dart`
- `lib/features/sources/source_capabilities.dart`
- `android/app/src/main/kotlin/com/lagradost/cloudstream3/network/CloudflareKiller.kt`
- `android/app/src/main/kotlin/com/lynxd/movexa/extensions/CloudStreamHost.kt`
- `test/source_capability_test.dart`

## 17. Real Hindi badge, DUB fallback, first-launch language sheet

**Done.** `posterLanguageBadge` prints HINDI (or another language) only when the
metadata title or an installed source observation really contains that audio.
Choosing a content language never translates, renames or suffixes metadata
titles: it only chooses which badge to prefer, and the metadata-language
fallback stays English unless the user changes it explicitly. A selected
language that a source does not confirm keeps the truthful `DUB`/`SUB` fallback
instead of inventing the language. `SourceLanguageDetector` sweeps every installed,
enabled, runnable streaming extension for each visible poster, searches the display
title plus TMDB's original title and AniList's romaji/English/native/synonym
spellings, loads the matched media, reads episode `dub` labels, treats MovieBox-style
`[Hindi]` result tags as real source evidence, probes link names and records only
the audio languages the source actually returned. `SourceCapabilityStore`
persists those observations under the metadata id and title; a proven language is
cached for 12 hours and a miss for 30 minutes. A persisted source-install epoch
marks older misses stale, and `SourceLibrary.revision` re-asks visible badges, so
installing or enabling MovieBox rechecks the next poster immediately. Reading
types show no language badge. The first-launch `Choose your content language`
sheet exists, marks itself answered on Skip, and is versioned so existing
installs see the current step once. Manual Wrong title picks feed the same
observations, because the chosen source is loaded under the metadata title too.

- `lib/core/content/title_language.dart`
- `lib/core/ui/poster_badges.dart`
- `lib/core/settings/app_settings.dart`
- `lib/features/sources/source_capabilities.dart`
- `lib/features/sources/source_language_detector.dart`
- `lib/features/settings/content_language_sheet.dart`
- `lib/features/home/home_screen.dart`
- `test/source_capability_test.dart`, `test/batch_a_m2_test.dart`,
  `test/source_language_detector_test.dart`, `test/batch_a2_m1_test.dart`

## 18. Download menu has a language selector

**Done.** The download sheet's Language dropdown combines episode dub labels,
metadata languages and installed-source observations, seeds from the detail
drawer's pinned language first and then the content-language setting (an
explicit `Original` leaves the filter at Any), matches language words
(`Hindi` ↔ `Hindi Dub`), filters episodes and passes the chosen language into
every queued download task. Queued episode downloads also keep the source
episode artwork for the Downloads row.

- `lib/features/detail/download_sheet.dart`
- `test/dash_download_test.dart`

## 19. Video lag

**Done.** The player's controller listener throttles UI rebuilds to 220 ms
instead of rebuilding on every video frame tick; progress and frame saves stay
on their own timers. Remote DASH/HLS hints are only sent for real manifest URLs.

- `lib/features/player/local_video_player_screen.dart`
- `test/player_controls_test.dart`, `test/playback_source_test.dart`

## 20. Manga reader does not cut images

**Done.** Paged mode defaults to `Fit screen` (`BoxFit.contain`) and the paged
reader keeps the full page inside the viewport; long-strip mode keeps intrinsic
page height. Existing installs stored on `Fit width` / `Original` are migrated
to `Fit screen` once, while any later manual choice still wins. Crop borders
remains an explicit, default-off setting.

- `lib/features/reader/manga_reader_screen.dart`
- `lib/core/settings/app_settings.dart`
- `lib/features/settings/reader_settings_screen.dart`
- `test/settings_controller_test.dart`, `test/reader_parity_test.dart`

## Automated gate

- `flutter analyze --no-pub` — clean.
- `flutter test --no-pub` — **608 tests passed**.
- Profile APK rebuilt from this tree; hash recorded in
  `docs/SESSION_BACKUP_SOURCE_STREAMING.md`.

## Device pass (11 Dec 2026)

The phone (`RZ8N824RNGF`, SM-A217F) came back online and the profile APK was
installed. Checked on the phone:

1. **Exit popup:** first back showed `Press back again to exit`; the second back
   returned to the launcher (`dumpsys` reported `com.sec.android.app.launcher`).
2. **DASH offline:** the downloaded `Fool Night · Red Spider Lily` task is
   `isDash: true` with a `manifest.mpd` and 581 segments (91,283,020 B). With
   Wi-Fi and mobile data off, the episode row opened the player and Resume
   rendered the episode. The local download was removed after the check.
3. **Download row:** poster, `1080p · Subbed · MovieBox · 87.1 MB`, green tick
   and Play/Remove menu all rendered. The MB label is confirmed on device; the
   in-progress time-left caption was not caught before the 88 MB episode
   completed, and stays covered by `test/hls_download_test.dart`.
4. **Downloads layout:** Movies & Series, Anime, Manga and Novels sections,
   title folders and episode rows all render; removal deleted the files.
5. **Detail and sheet:** art title, Play/Download, source bar, TMDB episode
   thumbnails, session/language pills, the language menu, the download sheet's
   Batch/One by one, quality, audio, Language (`Any language`) and subtitles
   controls, and Wrong title search/pin all worked.
6. **Sources:** 64 installed sources listed; Mangayomi group, its search/filters
   and source preferences (language, quality, dubbed audio, adult filter,
   reset) opened.
7. **Home:** the launch content type is Movies & Series (Avengers hero and
   streaming services), with `Original KDrama` and `Original CDrama` rails after
   Trending TV Series.

Captures were pulled to `visual_ref/verify/` (gitignored) and the phone folder
`/sdcard/MOVEXA_TEST` was deleted.

Everything else in this checklist is implemented and covered by the automated
suite.

## Follow-up requested after the device pass (11 Dec 2026)

The owner asked for three Downloads changes after the checklist pass:

1. **Folder drill-in:** the Downloads index is now title folders only. Tapping
   the card or its main poster opens that title's folder instead of expanding
   episode rows on the index.
2. **Detail-style folder page:** `DownloadFolderScreen` uses a large
   `SliverAppBar` hero with the title poster, the same dark gradient and title
   treatment as the title detail page, then metadata pills and the downloaded
   episode/chapter rows underneath.
3. **Background + speed:** Android runs a `dataSync` foreground service with a
   wake lock while downloads are active; DASH uses up to 16 parallel segment
   workers (HLS batches up to 8), with at most three episodes downloading at
   once and the segment budget split across them.
4. **Selected-language badges:** first open shows the content-language picker
   once (versioned so existing installs see it after this update). Home posters
   draw the chosen language at the top right when the title really has that
   audio — its original language, a metadata dub list, or an installed-source
   observation — and keep the truthful DUB/SUB fallback otherwise. Selecting
   English on a verified English original now reads `ENGLISH`, while an
   unverified English dub claim stays `DUB`.

The automated and device gates for these follow-ups are recorded below once
the rebuilt profile APK is verified. `flutter test --no-pub` currently passes
all 613 tests, including the selected-language badge and versioned first-open
picker coverage.

## Known limits beyond the checklist

- **Reading chapter files:** streaming episode downloads are real DASH/HLS/MP4
  files, but `ChapterDownloadsScreen` (Manga/Novel per-title downloads) is still
  the local sample: it creates no files and makes no network request. The
  Downloads screen's four sections and their rows are real. Mihon exposes page
  lists (`MihonHost.pages`), so real manga chapter files can be wired as a
  separate follow-up; CloudStream manga extensions expose no page API and
  LNReader is metadata-only.
- **Novel text fetch:** no network text source is wired for novel chapters yet.
