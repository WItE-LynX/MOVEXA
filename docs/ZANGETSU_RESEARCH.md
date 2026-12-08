# Zangetsu research — settings, source resolve, player

Research done on the owner's phone (`RZ8N824RNGF`) against the installed
Zangetsu build (`com.spyou.watch_app`) on 8 Dec 2026. Screenshots are in
`visual_ref/verify/z_*.png`. This document records what the app does, what
MOVEXA already has, and what is still missing.

> Scope note: MOVEXA keeps `video_player`/ExoPlayer. Zangetsu features that
> need a different engine (media_kit/libass, Anime4K shaders, ExoPlayer
> buffer tuning, embedded audio-track enumeration) cannot be copied as dead
> switches; MOVEXA only stores a control when the player actually reads it.

## 1. Zangetsu settings index

Profile → `...` → **App settings**:

| Section | What it contains |
| --- | --- |
| Profiles & account | Watching as profile, e-mail |
| Account & sync | Trackers, Discord, backup, sync |
| Sources | Providers, Source Priority, Streaming region, Source health, Source updates, Auto-update extensions |
| Playback | All video-player defaults (below) |
| Reading | Manga and novel reader defaults (below) |
| History | Streaming / Manga / Novel tabs, grouped by day, per-item remove, clear-all |
| Downloads | Downloads manager, Storage, Torrents |
| Interface | Theme & colour, Icon/splash/banner, Poster cards, Customise Home, Navigation bar, Search layout, Batch download style, Title language, Metadata, App language |
| Notifications | New-episode alerts |
| Advanced | DNS, privacy, logs |
| About | Updates, support, version |

### Playback (full list)

Quality & audio:

- Default quality — Auto / fixed
- Default audio (anime sub/dub) — Dub
- Default speed — 1×
- Video decoder — Hardware+ (recommended)
- Video renderer — Auto (recommended)
- Anime4K Enhancement — Off

Player:

- Default player — Built-in
- Auto-switch player — Experimental; retry failed playback
- Player controls — reorder or hide buttons on the play bar

Playback:

- Resume playback — continue where you left off
- Ask before jumping — opening something other than the resume point offers to look without moving progress
- Auto-add to My List — add a title when you start watching
- Auto-track — AniList / MyAnimeList / Simkl updates while watching
- Close confirmation — press back twice to exit
- Autoplay next episode
- Auto-skip filler episodes (anime only)
- Autoplay trailer
- Play trailers in HD (up to 1080p)
- Skip intro button (when detected)
- Auto-skip opening / recap / ending
- MegaSkip button (any video) + MegaSkip duration 5–180 s (default 90 s)
- Seek Duration (default 10 s)
- Keep screen on
- Orientation lock — System / Portrait / Landscape (default Landscape)
- Auto picture-in-picture — shrink to a floating window when leaving the app
- Player info overlay
- Show quality label (e.g. 1080p on the top-right)

Gestures:

- Double-tap skip — 10 s
- Gesture controls — swipe left brightness, right volume
- Swipe to seek
- Hold for 2× speed

Cache:

- Video buffer size — Default (128 MB)
- Video buffer length — Default (60 s)
- Clear image & video cache (shows current size)
- Android player cache — optional memory and storage caching

Subtitles:

- Styled subtitles (libass) — real .ass styling
- Subtitle style — font, colour, outline, opacity, size, position
- OpenSubtitles API key — online subtitle search
- Subtitle language — English
- Auto-download subtitles when the source has no track in your language
- Auto-translate subtitles when the source has none

### Reading / Reader

Manga:

- Reading mode — Left to right (also RTL / vertical)
- Fit — Contain
- Show page number
- Background — Black / white / etc.
- Colour filter — None
- Orientation lock — System
- Double-page (landscape)
- Crop borders
- Preload pages — 6 (slider)
- Keep screen on
- Fullscreen
- Manga page translation, translation appearance
- Tap zones

Novel:

- Font — Inter
- Theme — Dark
- Font size — 16
- Line height — 2.1
- Margin — 20
- Justify text
- Text direction — Auto
- Paragraph spacing — 8
- Paginated (book pages vs continuous scroll)
- Keep screen on
- Fullscreen

### Sources / providers / repositories

Providers screen shows one card per ecosystem with counts and an ACTIVE
badge:

- 121 sources ready, 5 ecosystems, Active: MovieBox, 29 updates available
- ALL — Mangayomi
- STREAMING — Zangetsu (built-in JS, 2 sources), Stremio (1 addon),
  CloudStream (34 sources · 21 repos · 15 updates, ACTIVE),
  Aniyomi (12 sources · 14 updates)

CloudStream screen:

- Tabs **Installed | Repositories**, search field
- Installed groups by repo (`INDFLIX 3`, `CLOUDX 3`, `PHISHER REPO 19`, …)
- Each source row: icon, name, `cloudstream`, enable toggle, settings
  (sliders) and delete; disabled rows are dimmed
- FAB **+ Add CloudStream repo**
- Repositories tab: each repo card has name, `X of Y installed · author`,
  update badge, kebab; rows show language · content types and
  `Install` / `Update → vN`
- Source Priority orders Auto Resolve; Source health tests every source;
  Source updates notifies; Auto-update extensions installs updates.
- Zangetsu shows no observed language counts in its priority list; MOVEXA adds
  **Smart priority** on top of the same manual order (see below).

### Interface / theme / poster cards

- Theme & colour: accent swatches (Default, Blue, Violet, Emerald, …),
  Material You, Pure black, background colour, Adaptive colour from poster,
  title artwork (logo instead of text), app font, animate lists, animation
  style, reverse episode list always
- Poster cards: live preview, Portrait/Landscape shape, Small/Default/Large
  sizes for both, title treatment
- Customise Home (row order/visibility), Navigation bar (tabs + order),
  Search layout (Vertical grid), Batch download style (Classic)
- Title language, metadata provider (AniList · TMDB), app language

## 2. Source resolve flow (observed)

1. Open a title. Movie detail shows **Play**, **Download** and an
   **Auto Resolve** row with the active provider (e.g. `CS · CineStream`)
   plus a kebab.
2. Tapping Auto Resolve opens a source picker bottom sheet:
   - search sources
   - `All | Zangetsu | CloudStream | Aniyomi`
   - **Auto Resolve** — “Try every installed source until one matches”
   - PINNED sources (`Ani · KickAssAnime`, `CS · MovieBox`, …)
   - SOURCES list with pin and kebab per row
3. Choosing a provider and pressing Play shows a full-screen
   **“Finding the best source…”** state with a progress bar. It resolves
   before opening the player.
4. For an episode, the page exposes chips **Server · …**, **Audio**,
   **Subtitles**, **More**; the Server chip opens a **Sources** sheet with
   already-resolved variants, for example:
   `MovieBox DASH Hindi Audio · 1080p`,
   `MovieBox HLS Original Audio · 720p`, … Selecting one switches server.
5. The player's source button opens the same Sources sheet mid-playback.

## 3. Player map (observed)

Full-screen landscape player:

- Top: back, title + `E1 · S1E1`, cast, lock, gear
- Centre: seek-back, play/pause, seek-forward / next episode
- Bottom: elapsed / duration, progress bar with chapter ticks, `+90s`
  MegaSkip, speed label; left cluster rotate, CC, HQ, sources, more;
  right cluster PiP, aspect, fullscreen
- Gear opens the app **Settings root** (not an in-player settings sheet).
- CC opens a combined **Audio + Subtitles** sheet:
  - audio tracks (`Portuguese · Stereo · AAC`, Default)
  - subtitle preferred language, Off / English
  - subtitle delay (− / + / reset, 0.00 s)
  - auto-sync: “tap when you HEAR a line, then when its SUBTITLE appears”
    with **Voice heard** / **Subtitle seen**
- HQ opens a **Quality** sheet (`720p`, `480p`, current checked).
- Sources opens resolved links with provider, format, audio and quality.
- More opens: Decoder · HW+, Anime4K Enhancement, Colour, Snapshot,
  Sleep timer, Picture-in-picture.

## 4. MOVEXA current state and gaps

Already present:

- Custom player with orientation, lock, gestures (brightness/volume/seek),
  double-tap seek, hold-2×, speed list, resume prompt, aspect cycle,
  controls auto-hide, clock/battery/remaining, keep screen on,
  subtitle size/colour/outline/background/position/delay, external
  subtitle files, extension HTTP headers, HLS/MP4 playback, PiP not yet.
- Player settings/controls/reader settings screens with wired preferences.
- Source links sheet with background polling, play and download.
- CloudStream provider/repo UI exists (installed list, add repo).

Implemented in MOVEXA (this pass, uncommitted):

1. In-player **Sources / Quality / Audio** switching from the resolved
   link list. `PlaybackSource` keeps the whole ladder, a checkmark marks the
   current mirror, and switching preserves the playback position.
2. **Sleep timer** in the player's More sheet (15/30/45/60 min, end of video,
   off).
3. **MegaSkip** button with a 5–180 s range (default 90 s), stored as
   `player.megaSkip` and shown in Settings.
4. **Close confirmation** (press back twice) with `player.closeConfirmation`.
5. **Quality label** chip and **player info overlay** (source · format ·
   audio · speed · sleep), both toggles stored and switchable in More.
6. **Subtitle track picker + delay stepper** in the CC sheet, including Off,
   extension tracks, local file import and ±0.5 s delay.
7. **Play best source** in the extension links sheet. It matches the default
   quality (`player.quality`) and audio (`player.audioLanguage`) preferences;
   opening a specific row still honours the row that was tapped.
8. **Autoplay next episode** for series resolved by an extension, now with an
   **Up Next** card and a 3–30 s countdown (`player.nextEpisodePopup`,
   `player.nextEpisodeCountdown`, default 6 s). Play now skips the wait;
   Cancel stays on the finished video.
9. Settings rows for all of the above, plus separate **Swipe to seek** and
   **Hold for 2× speed** toggles (both default on).
10. **Arrangeable player controls** (`player.controlsTop`, `player.controlsLeft`,
    `player.controlsRight`) with a Zangetsu-shaped editor: live preview, move
    menu, drag reorder, reset and a five-button top-bar cap. Defaults are
    top `info`; left `speed, tracks, quality, sources, more`; right
    `rotate, fit`. More is pinned and hidden controls stay reachable from the
    player's More sheet.
11. **Seek bar style** Normal / Wavy (`player.seekbarStyle`) with a three-ribbon
    painted bar, and a **Skip buttons** toggle for the 10-second transport
    buttons (`player.seekButtons`).
12. **Selectable info-overlay fields** for source, format/audio, speed and sleep
    (`player.info.source/format/speed/sleep`), so the overlay can stay minimal.

Verification:

- `flutter analyze --no-pub` clean; `flutter test --no-pub` 518 passed
  before the new playback-source tests, which add 7 passing cases.
- Profile APK installed on `RZ8N824RNGF`; Settings → Video player renders
  and persists the new rows (device screenshots `m11`–`m13`).
- Real extension playback still blocked by AnimePahe's interactive
  Cloudflare challenge, so the in-player sheets are not yet verified with a
  live extension link. Local-player verification was interrupted when ADB
  lost the phone at 12:25; re-run when the device is connected again.

Engine-limited, intentionally not shipped as dead toggles: decoder/renderer
override, Anime4K, libass styled ASS rendering, ExoPlayer buffer size/cache,
auto-translate subtitles, auto-skip filler/OP/ED from provider timestamps,
picture-in-picture and background play.

## 5. Auto Resolve + smart language ranking (MOVEXA)

MOVEXA opens a title's detail screen, waits for metadata, then sweeps the
installed streaming sources in priority order for an exact normalized-title
match with a non-empty episode list. Leaving the screen cancels the sweep and
a successful match is cached so the next open resolves without searching
again (the cached record is re-loaded, never trusted blindly).

**Smart priority** (default on, `sources.smartPriority`) reorders that sweep
by what each source was actually seen offering:

- audio languages parsed from resolved link names (`Hindi + English Audio`),
- subtitle languages from the extension's subtitle list (ISO codes folded to
  names, duplicates removed),
- sub/dub episode counts from `loadMedia` (`subCount`/`dubCount`, with a
  fallback count from per-episode `dub` labels for older native builds).

Score weights: 4 per audio language, 3 per subtitle language, +2 when any
dubbed episodes exist, +1 when any subbed episodes exist. Ties keep the
manual Source Priority order, so drag order still matters when smart
priority is off. A source with no observations scores zero and keeps its
manual position; nothing is invented.

Native `CloudStreamHost.loadMedia` now emits `subCount`/`dubCount` from the
`DubStatus` episode groups (movies/TV leave them 0), and the Dart
`ExtensionMedia` carries them. Capabilities are recorded by Auto Resolve,
`SourceBrowseScreen` (load, link sheet, quick play) and detail playback, and
persisted per source in SharedPreferences (`sources.capability.<id>`).

The Source Priority screen shows the top measured source with a **Best
languages** badge and the observed language/subtitle counts per row, plus a
switch to return to pure manual order. Device verification of the ranking is
pending until `RZ8N824RNGF` reconnects.
