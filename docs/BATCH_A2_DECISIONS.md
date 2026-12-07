# Batch A2 — decisions and judgement calls

Task: `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
Started: 1 December 2026. Each entry records what was ambiguous, what was measured, and what was chosen. Questions that need the user are repeated in the final ASK list.

## D-TOK-68 — hero height interpretation (CR-35)

**Measured before change**

- Widget/layout test surface: 360 × 800 dp; hero and the Schedule/Genres tiles share the same line at 400 dp, i.e. **0.500** of the layout height. The old assertion in `phase41_m3_test.dart` was exactly 0.50.
- Device capture 720 × 1600 px (`visual_ref/verify/ui_home_ms2.xml`): hero ends and the Schedule tile begins at y = 787 px. The app's usable height in that dump is 1574 px (1600 px screen minus the 26 px navigation-bar area used by the Flutter view), so the line is **787 / 1574 = 0.500**. Relative to the full screenshot it reads 0.492.

**Conflict**

CR-35 says to make the hero taller, extend it down to where the tiles start today, and move the tiles down by however much the hero grows. In the shipped layout the hero already ends exactly where the tiles start, so "down to that line" produces zero growth and zero tile movement. The only reading that satisfies "make the hero taller" and "move the tiles down" is to treat the measured 0.50 line as the minimum and choose a visibly taller hero above it.

**Chosen interpretation**

- Hero fraction: **0.58** of the layout height (was 0.50). This is a deliberate, visible increase of 0.08, not an accidental side effect.
- Tiles now begin at the new hero bottom: 913 px in the 720 × 1600 device capture = 913 / 1574 = 0.58 (0.571 of the full screenshot). Delta from the measured old line: +126 px, +0.08.
- Layout tests assert `AppSizes.heroHeightFraction` (0.58 ± 0.01) at 1080 × 2256 and 720 × 1600 and assert the first quick tile top equals the hero bottom.
- Full-bleed top, both fades, the logo/text lock-up, the top buttons, the page dots and the 8–15 % artwork zoom (12 %) are unchanged. Parallax remains 24 dp and is skipped in reduce-motion.
- If the user intended "keep 0.50, only remove a perceived gap", the single-line revert is `AppSizes.heroHeightFraction = 0.5` plus the two test values. Logged for the ASK list.

## D-TOK-69 — catalogue expansion and truth rules (CR-38)

- The local catalogue is now **46 titles per content type** (6 handcrafted seeds + 40 deterministic originals), well above the 40 minimum. All titles are fictional; no third-party title, poster, logo or metadata was added.
- Anime kinds: Anime (Japan), Donghua (China), Korean animation (South Korea), Western animation (USA/UK/France/Canada/Germany). Origins are enforced by test, not by convention.
- Manga kinds: Manga (Japan), Manhwa (South Korea), Manhua (China), Comics (USA/UK/France), Webcomic (creator origin: USA/UK/Canada/Brazil), Webtoon (South Korea).
- Novel kinds: Light novel (Japan), Web novel (creator origin), Chinese web novel (China), Korean novel (South Korea), Western fiction (USA/UK/Canada/France/Germany).
- Movies & Series carry format (Movie/Series/other), origin and real audio/subtitle arrays. Every derived filter value has at least one result because filters are built from the visible entries.
- Manga and Novels keep translation data for detail pages but never expose a language badge, `[Language]` suffix, DUB/SUB marker or language facet. Ratings remain top-left on every poster; language stays top-right.
- Old fixtures that asserted reading-language badges/suffixes were updated to the new CR-38 rule; the data they test was not deleted.

## D-TOK-70 — Sources wording outside the dock (CR-36)

The S16 route, enum value, root-tab entry and stub screen are gone. The settings section formerly called "Sources & trackers" is now "Services & trackers"; the dead "Providers hub", "Source priority" and "Source health" rows were removed rather than left as links to gated stubs. Tracker, streaming-service, Discord and TV-pairing rows remain because they are clearly gated services, not a source-catalogue mechanism. S15/S27/S28 route stubs still exist for the settings audit (M7) but are no longer reachable from Settings.

> **Superseded 7 December 2026:** CR-72 restored S16, and the owner's source-settings flow now intentionally exposes Settings → Sources and the Sources-tab gear. Repository **metadata** is now fetched on demand so a real CloudStream repo lists its sources; extension binaries are still never downloaded or executed. See `docs/SOURCE_SETTINGS_STATE.md`; the removal above applies only to the pre-CR-72 shell.

## D-TOK-71 — Tokens dock icon

The dock uses `Icons.workspace_premium_rounded` (crown/medal) for the Tokens tab, not the two-circle `toll` glyph, so the tab reads as the requested token/crown destination. The S74 screen itself keeps its existing card language and glass; the dock badge shows the same local mock balance as the screen (42 in the signed-in scenario, hidden at zero).

## D-TOK-72 — Performance mode semantics changed for CR-45

On no longer only halves blur; it removes the dock/menu/sheet `BackdropFilter` entirely and keeps the tinted glass, border and gradient, so the glass look remains without the full-surface GPU pass. Auto is now a real governor: two consecutive short (90-frame) recorder windows over the CR-45 thresholds switch it to the reduced mode, six calm windows restore it, and `ActivityManager.isLowRamDevice()` starts it reduced on low-RAM phones. A manual On/Off is never overridden. The old CR-22 assertion (`glassBlurScale == 0.5` On) was updated to `0`; the Phase 4.1 report's claim that Off removes blur was inverted, and this fixes the intent. Cold-start warm-up (first Home window ~17.6 %) is documented as remaining, not hidden.

## D-TOK-73 — CR-37 designs, exact X split, and mode envelopes

**Designs.** The three supplied 1024 px icons are carried into the app as X, M and Dragon. X is the default. Legacy persisted values migrate without showing a wrong mark: `classic` → M, `crescent` and `defaultFace` → X, `dragon` → Dragon. The old `preview_classic`, `preview_crescent` and `preview_default` assets were deleted rather than left as dead files.

**X artwork split.** The X arrival uses two PNGs produced from the supplied `assets/branding/logo.png`, not glyphs or drawn slash shapes. `tools/generate_launch_assets.py` assigns every opaque pixel of the supplied artwork to exactly one stroke and verifies the partition before writing: the red ribbon goes with the bottom-left-to-top-right piece, the white/grey pixels go to the nearer diagonal, and the union is byte-for-byte the original (colour and alpha). The top-left-to-bottom-right piece enters from the right; the bottom-left-to-top-right piece enters from the left. They meet with an `easeOutBack` overshoot, the scale pop is 1.0 → 1.08 → 1.0, then the impact ring/sparks fire. Once formed, the widget swaps to the full `logo.png` itself, so the hold frame is literally the supplied asset; a pixel comparison against a plain `Image.asset` of the same file is a test (`test/goldens/launch_x_hold.png`).

**M and Dragon.** M is clipped into three vertical slices that slide/rotate in from left, above and right; the formed mark is the full M asset. Dragon draws a ring and reveals the artwork through a growing rounded-rectangle mask; the formed mark is the full dragon asset. Each has its own impact colour (X `#FF3B5C`, M `#FF8A3D`, dragon `#B36BFF`) so no design reuses another design's motion or accent.

**Modes.** Full is 2.6 s, Short 1.4 s and Off a static 1.6 s hold. Full and Short share the same phase order and boundaries (hand-off, arrival, fuse, impact, hold, zoom); Off never animates. The settings preview plays the real `LaunchMark`; after completion it holds the full static mark instead of ending black, and Replay restarts from zero. Reduce motion fades the final mark regardless of mode. Reset restores both the X design and Full.

**Device capture limitation.** Debug cold start on `RZ8N824RNGF` takes ~7–8 s before the splash and `screenrecord` samples at roughly 6–10 fps. The X/M/dragon Full preview recordings (from the real widget at 15 fps extraction) show the arrival/fuse/impact/hold sequence; the cold-launch recordings prove the actual S01 splash uses the chosen design. Short's 0.32 s arrival can fall between recorder samples, so its evidence is the Short preview recording plus the measured cold-start saving (profile picker at ~6.9 s versus ~8.6 s for Full); the phase order and durations are asserted in `test/batch_a2_m3_test.dart`.

## D-TOK-74 — Android launcher alias timing

The manifest exposes three activity-aliases (`LauncherX`, `LauncherM`, `LauncherDragon`) and X is enabled by default. `MainActivity` enables the chosen alias and disables the other two through `PackageManager.setComponentEnabledSetting(..., DONT_KILL_APP)`. On Android, disabling the alias that launched the current task finishes that task even with `DONT_KILL_APP`, which would interrupt the live preview if the alias changed immediately in Settings. The switch is therefore deferred to `AppLifecycleState.paused`/`detached` in `MovexaApp`; choosing a design persists at once, the preview finishes undisturbed, and the launcher icon changes when the user leaves MOVEXA. Startup alias sync was removed from `main.dart` so opening the app never fights the persisted choice.

Device proof: with the task on Dragon, selecting M and pressing Home moved `enabledComponents` to `com.lynxd.movexa.LauncherM` while PID 1902 survived; selecting X and pressing Home moved it to `LauncherX` while PID 5789 survived. Launcher search showed the changed icon. The task is intentionally finished once when the alias changes; this is the platform behaviour, not a crash. Some launchers refresh the home screen only after a swipe; the Settings caption says so.

## D-TOK-75 — CR-39 facets and CR-40 segment scope

**Facets.** The sheet is rebuilt from the current type's data. Values are stored as the labels the sheet shows; India regions are stored as `India · Hindi`, `India · South Indian` and `India · Other Indian` so a chip cannot be mistaken for a free country. `India` and its regions are mutually exclusive (choosing the parent drops the narrower values and vice versa); the Asian shortcut selects Korean, Japanese, Chinese, Thai and India and drops any India region, exactly as CR-39 asks. Counts are generated from the same predicate the grid uses; zero-result options are omitted rather than shown disabled. Kind, format, origin, audio, colour, status, demographic and season values all live in one immutable filter object, and year/rating/sort stay single-choice. See All remembers its filter object in an in-memory session map keyed by page; the process exiting resets it.

**Rail segments.** A rail only shows segment chips that have at least one title in that rail's current local data. General rails such as Trending Now therefore show the full requested set (Mix, Movies, Series; or Mix, Series, Movies for Anime), while format-specific rails (Top Movies, Top Series, Anime Movies) show only the meaningful subset. This avoids a chip that opens an empty row and follows the task's "rail data must really respond" line. Rail choice is remembered per type and rail id for the app session, is shared by Home and that rail's See All page, and combines with the page's CR-39 filters.
## D-TOK-76 — CR-41 supplied streaming logos and provider list

**Mapping.** All 78 supplied primary PNGs were mapped (no unmatched
files) to 73 unique logos and 78 provider entries: the 12 existing
providers stay, 66 new providers come from the remaining files, and
only the 5 alias files collapse. The five existing providers have
no supplied file and keep the neutral initial tile: `jiohotstar`, `hulu`, `peacock`, `sonyliv`, `zee5`. The full mapping is in `docs/BATCH_A2_LOGO_MAP.md`.

**Types.** Movies & Series is carried by every provider except
Crunchyroll. Anime is carried by Crunchyroll plus Netflix, Prime
Video, Disney+, JioHotstar, Apple TV+, Hulu, Paramount+, Peacock,
Plex, Pluto TV, Rakuten TV, Tubi TV, YouTube Free and YouTube Premium
(15). Manga and Novels have no streaming provider. The expanded local
catalogue now assigns provider ids from those same pools, so every
provider page has at least one title of a type it carries.

**Home row.** Home shows a curated 12-provider row, all with a
supplied logo and local titles (crunchyroll, netflix, prime, disney, hbo, apple, paramount, mubi, plex, tubi-tv, pluto-tv, youtube-premium). See All still lists all 78.

**Tiles.** Logos are 256 px square PNGs with transparency, shown with
12 % padding inside a consistent rounded tile (radius 28 % of the
tile). Every logo was reviewed on both backings. All 21 supplied
`alternates-on-light` files are bundled and used on the light tile.
Dark marks keep a light tile in both themes: `crunchyroll`, `disney`, `hbo`, `apple`, `paramount`, `acorn-tv`, `amazon-mx-player`, `arrow`, `broadwayhd`, `curiosity-stream`, `curzon-home-cinema`, `discovery-plus`, `eventive`, `hoichoi`, `kocowa`, `magellan-tv`, `mubi`, `now-tv`, `now-tv-cinema`, `paramount-plus-premium`, `plex`, `rakuten-tv`, `shahid-vip`, `shudder`, `sky-go`, `stv-player`, `sun-nxt`, `true-story`, `tubi-tv`, `youtube-free`, `youtube-premium`. White or very light marks keep a dark tile in both themes: `prime`, `channel-4`, `channel-4-plus`, `guidedoc`, `itvx`, `itvx-premium`, `stupid-co`, `takflix`. The remaining 34 coloured marks follow the theme (dark tile in dark mode, light
tile in light mode).

**File map.** Every supplied primary file:

- `crunchyroll.png` -> `crunchyroll` (Crunchyroll, lightTile)
- `netflix.png` -> `netflix` (Netflix, auto)
- `amazon-prime-video.png` -> `prime` (Prime Video, darkTile)
- `disney-plus.png` -> `disney` (Disney+, lightTile)
- `hbo-max.png` -> `hbo` (HBO Max, lightTile)
- `apple-tv.png` -> `apple` (Apple TV+, lightTile)
- `paramount-plus.png` -> `paramount` (Paramount+, lightTile)
- `acorn-tv.png` -> `acorn-tv` (Acorn TV, lightTile)
- `amazon-mx-player.png` -> `amazon-mx-player` (Amazon MX Player, lightTile)
- `arrow.png` -> `arrow` (Arrow, lightTile)
- `arte.png` -> `arte` (ARTE, auto)
- `artiflix.png` -> `artiflix` (Artiflix, auto + light variant)
- `artify.png` -> `artify` (Artify, auto)
- `bbc-iplayer.png` -> `bbc-iplayer` (BBC iPlayer, auto)
- `bfi-player.png` -> `bfi-player` (BFI Player, auto + light variant)
- `bloodstream.png` -> `bloodstream` (Bloodstream, auto)
- `brew.png` -> `brew` (Brew, auto + light variant)
- `broadwayhd.png` -> `broadwayhd` (Broadwayhd, lightTile)
- `caixaforum-plus.png` -> `caixaforum-plus` (CaixaForum+, auto + light variant)
- `channel-4.png` -> `channel-4` (Channel 4, darkTile)
- `channel-4-plus.png` -> `channel-4-plus` (Channel 4+, darkTile)
- `channel-5.png` -> `channel-5` (Channel 5, auto)
- `cultpix.png` -> `cultpix` (Cultpix, auto)
- `curiosity-stream.png` -> `curiosity-stream` (Curiosity Stream, lightTile)
- `curzon-home-cinema.png` -> `curzon-home-cinema` (Curzon Home Cinema, lightTile)
- `dekkoo.png` -> `dekkoo` (Dekkoo, auto)
- `discovery-plus.png` -> `discovery-plus` (Discovery+, lightTile)
- `docalliance-films-dafilms.png` -> `docalliance-films-dafilms` (Doc Alliance Films, auto)
- `docsville.png` -> `docsville` (Docsville, auto + light variant)
- `eventive.png` -> `eventive` (Eventive, lightTile)
- `filmtap.png` -> `filmtap` (FilmTap, auto + light variant)
- `filmzie.png` -> `filmzie` (Filmzie, auto + light variant)
- `flix-premiere.png` -> `flix-premiere` (Flix Premiere, auto + light variant)
- `found-tv.png` -> `found-tv` (Found TV, auto + light variant)
- `guidedoc.png` -> `guidedoc` (GuideDoc, darkTile)
- `hayu.png` -> `hayu` (Hayu, auto)
- `hoichoi.png` -> `hoichoi` (Hoichoi, lightTile)
- `itvx.png` -> `itvx` (ITVX, darkTile)
- `itvx-premium.png` -> `itvx-premium` (ITVX Premium, darkTile)
- `jolt-film.png` -> `jolt-film` (Jolt Film, auto + light variant)
- `justwatch-tv-plus.png` -> `justwatch-tv-plus` (JustWatch TV+, auto + light variant)
- `kableone.png` -> `kableone` (KableOne, auto + light variant)
- `klassiki.png` -> `klassiki` (Klassiki, auto)
- `kocowa.png` -> `kocowa` (Kocowa, lightTile)
- `magellan-tv.png` -> `magellan-tv` (Magellan TV, lightTile)
- `movieme.png` -> `movieme` (MovieMe, auto)
- `moviesaints.png` -> `moviesaints` (MovieSaints, auto + light variant)
- `mubi.png` -> `mubi` (MUBI, lightTile)
- `now-tv.png` -> `now-tv` (NOW, lightTile)
- `now-tv-cinema.png` -> `now-tv-cinema` (NOW Cinema, lightTile)
- `paramount-plus-premium.png` -> `paramount-plus-premium` (Paramount+ Premium, lightTile)
- `pijama-films.png` -> `pijama-films` (Pijama Films, auto + light variant)
- `plex.png` -> `plex` (Plex, lightTile)
- `pluto-tv.png` -> `pluto-tv` (Pluto TV, auto)
- `rakuten-tv.png` -> `rakuten-tv` (Rakuten TV, lightTile)
- `revry.png` -> `revry` (Revry, auto + light variant)
- `runtime.png` -> `runtime` (Runtime, auto + light variant)
- `s4c-clic.png` -> `s4c-clic` (S4C Clic, auto + light variant)
- `shahid-vip.png` -> `shahid-vip` (Shahid VIP, lightTile)
- `shudder.png` -> `shudder` (Shudder, lightTile)
- `sky-go.png` -> `sky-go` (Sky Go, lightTile)
- `stupid-co.png` -> `stupid-co` (Stupid Co., darkTile)
- `stv-player.png` -> `stv-player` (STV Player, lightTile)
- `sun-nxt.png` -> `sun-nxt` (Sun NXT, lightTile + light variant)
- `takflix.png` -> `takflix` (Takflix, darkTile)
- `true-story.png` -> `true-story` (True Story, lightTile + light variant)
- `tubi-tv.png` -> `tubi-tv` (Tubi TV, lightTile)
- `uktv-play.png` -> `uktv-play` (UKTV Play, auto)
- `univer-video.png` -> `univer-video` (Univer Video, auto + light variant)
- `w4free.png` -> `w4free` (W4Free, auto + light variant)
- `wow-presents-plus.png` -> `wow-presents-plus` (WOW Presents Plus, auto)
- `youtube-free.png` -> `youtube-free` (YouTube Free, lightTile)
- `youtube-premium.png` -> `youtube-premium` (YouTube Premium, lightTile)

**Light variants bundled (21):** `artiflix.png`, `bfi-player.png`, `brew.png`, `caixaforum-plus.png`, `docsville.png`, `filmtap.png`, `filmzie.png`, `flix-premiere.png`, `found-tv.png`, `jolt-film.png`, `justwatch-tv-plus.png`, `kableone.png`, `moviesaints.png`, `pijama-films.png`, `revry.png`, `runtime.png`, `s4c-clic.png`, `sun-nxt.png`, `true-story.png`, `univer-video.png`, `w4free.png`.

**Alias files (mapped, not bundled twice):** `apple.png` -> `apple`, `disney.png` -> `disney`, `hbo.png` -> `hbo`, `paramount.png` -> `paramount`, `prime.png` -> `prime`.

## D-TOK-77 — CR-42 companion bundle, seed and first-free rule

**Supplied library.** The read-only folder contains 143 complete companion packages: 140 packs at 144 × 144 and 3 originals at 128 × 128, each with 7–46 PNG frames and 21 supplied clips (`idle`, `walk_front`, `walk_side`, `walk_back`, `smile`, `shy`, `joy`, `sit`, `sleep`, `guitar`, `sad`, `angry`, `melt`, `box`, `roll`, plus the remaining supplied reactions). Only frames referenced by those clips and the gallery preview are copied. Result: **2,422 frames, 53,547,587 bytes**; unreferenced frames and the 21 MP4 clips are not bundled. PNG is kept because the supplied art is already small; an earlier WebP trial was abandoned when it grew the total and the alpha edges.

**Seed and pricing.** All 143 packages become `assets/companions/<id>/` and one generated `companion_seed.dart`; `tools/generate_companion_assets.py` is re-runnable, supports `--check`, and is the only writer of that file and the pubspec markers. The source README implies every companion is free, which conflicts with CR-42. The first catalogue entry, **Hitori Gotou** (`hitori`), is `order 0` and free; the other 142 are locked at a flat **90 tokens** until pricing is supplied. Standing display height is 96 px on a phone at Medium size; the original 128 px packs are scaled with the same fit, so no art is cropped.

**Gallery.** Senpai is now a 143-entry gallery with All / Unlocked / Locked filters, preview frame, name, source, state and price, plus Summon/Dismiss. The header exposes the mock balance and a debug/profile-only dev menu that grants 300 tokens; release builds show the read-only balance and “Unlock with tokens, coming with accounts.” The family is exposed only through Senpai and Settings > Companion and artwork; there is no “Sources” tab or screen.

## D-TOK-78 — CR-42 mock token ledger and dev grant

The companion ledger is separate from the Phase 2 `tokenBalance` scenario fixture. `TokenService` has two implementations: `MockTokenService` (debug/profile) stores `settings_prefs.companion.mockTokens`, permits one dev grant of 300 tokens, spends exactly once per companion and persists unlocked ids; `ReadOnlyTokenService` (release) reports 0, refuses every spend and never writes an unlock. Unlocks are stored as a comma-separated id list plus the active id under `settings_prefs`; a reset of presentation settings keeps both the unlocks and the balance. This is a mock only: no accounts, purchases, secrets or keystores are involved, and the app states that the real ledger arrives with accounts.

## D-TOK-79 — CR-42 overlay, ticker, visibility and memory

**One layer, one ticker.** `CompanionOverlay` sits in `MaterialApp.builder` above routed content and below popups. The sprite is the only hit-testing rectangle; the rest of the layer passes taps through. A single `Ticker` drives the pose and walk state at a 24 fps cap (12 fps in Performance mode). One `RepaintBoundary` isolates the sprite, and frames are decoded with `ResizeImage`/`cacheWidth`/`cacheHeight` at the current sprite size × device pixel ratio (288 px at Medium on the 3× test device), not at 144 px source size. The first precache logs `MOVEXA_COMPANION id=… frames=… decodePx=… approxKb=… fps=… size=…`; the widget tests hold motion off so `pumpAndSettle` can finish.

**Rules.** A pure `CompanionBehavior` handles idle wander, sit after 9 s, sleep after a further ~16 s, touch/double/long-press reactions, drag → fall → flop, and only uses supplied poses. Haptics respect the Haptics setting. Visibility is scope-aware: Home only, the four main browsing tabs (Home, My List, Tokens, Profile), or every screen except launch, the profile picker, players and readers; popups hide it temporarily, and reduce-motion/Performance mode keep it visible but still. Drag and reaction clips are still selectable from Settings. The overlay is keyed by the active companion and reloads position when the companion or size changes.

## D-TOK-80 - CR-43 settings registry and audit

`lib/core/settings/settings_registry.dart` is the single list for the player, manga reader, novel reader and app preference groups: key, label, WIRED/REMOVED, owning surface and a note. `test/settings_registry_test.dart` fails if a Settings page writes an unregistered key, if a REMOVED key reappears in the UI, or if a WIRED key has no reader outside `lib/features/settings`. `docs/SETTINGS_AUDIT.md` lists all 80 rows (52 WIRED, 28 REMOVED) plus the typed reader rows and the older settings groups. There are no WIRED-LATER rows: a visible row must work or it is hidden. Removed rows stay documented with the feature each waits for (PiP, background play, language tracks, stream quality, remote page features, extra UI languages, app lock, Kids Mode).

## D-TOK-81 - CR-43 local media player

Playback is one screen, `LocalVideoPlayerScreen`, fed only by the Android system picker (`file_picker 13.4.0`): `FileType.video` for the movie and an optional `.srt`/`.vtt` file. `video_player 2.14.1` receives either a filesystem path (`VideoPlayerController.file`) or a SAF `content://` URI (`VideoPlayerController.contentUri`); no URL, provider, resolver, scraper or network request exists. The player implements orientation (Auto/Portrait/Landscape/System), brightness/volume swipes, horizontal scrub, double-tap seek (5/10/15/30 s), long-press 2x, default speed and a standard/extended speed list, five aspect modes, auto-hide (3/5/8 s/Never), clock/battery/remaining, lock, keep-screen-on, subtitle size/colour/outline/background/position/delay with a live Settings preview, resume prompt and saved position, and writes real progress into Continue Watching. PiP, background play, audio/subtitle track choice, quality and data saver are removed because a local file and this engine cannot provide them.

## D-TOK-82 - CR-44 tokens tab and shared ledger

The dock Tokens tab is the S74 screen, rebuilt from the shared design blocks. One local ledger lives under `settings_prefs.tokens.*`: balance, daily earned counter/date, Premium expiry and a 120-row append-only history. `MockTokenService` (debug/profile) implements the CR-44 formula `floor((2 * minutes - 15) / 15)` with a 15-token daily cap, a 300-token dev grant, simulated watch credit, 169 tokens = 7 days and 549 = 30 days, stacking onto an active expiry. M6's `companion.mockTokens` migrates once into `tokens.balance` and is deleted, so companion unlocks and the Tokens tab share one balance. `ReadOnlyTokenService` is the only release authority: zero balance, no history, no spend, no redeem, with the "earning starts with accounts" copy. Premium gates stay as specified.

## D-TOK-83 - CR-43 readers, app preferences and live effects

Reader settings now contain only rows both sample readers consume, plus the typed direction/fit/theme/font-size/line-height rows. Orientation defaults to Landscape and is applied through `FullscreenLandscape` with Auto/Portrait/Landscape/System; the novel reader supports scroll/paged, auto-scroll, font family, margins, alignment, indent, bold, brightness and keep-screen-on, and the manga reader supports scale, background, tap-zone inversion, volume keys, page counter, brightness, grayscale, invert, double-tap zoom, webtoon padding and keep-screen-on. App preferences wire startup content type after Who's watching, startup dock tab (with Remember last), larger tap targets, high contrast and bold text through `AppTheme.build`, and the cache limit through `AppCache`/Flutter's real image cache; cache clear measures decoded images plus temporary files. Startup type and tab now have widget tests.

## D-TOK-84 - CR-43 Player controls keeps only live rows

The Player controls page was still carrying an audio-track switch and quality/sleep rows that the local player never read. Audio-track selection is impossible with `video_player` and a single local file; quality and a sleep timer need a stream and a timer that this player does not have. The page now shows the three fixed transport controls as "Always on" and one real switch, **Subtitle button**, which hides the `.srt`/`.vtt` picker in the local player. `playback_prefs.audio` is deleted on load so an old dead value cannot survive. The player also records the saved position before the first position listener can run, awaits resume before `play()`, and refuses progress writes until the resume check completes; without that, opening a file with saved progress could overwrite it with 0 s. Because the device whitelist forbids operating the Android system picker, picked-file playback, subtitles, lock/aspect/speed and progress writes are documented as MANUAL with test evidence, never as device captures.

## D-TOK-85 - CR-46 systematic look pass

The re-check of S80, S84, S74, S52, S91, the language sheet, provider/filter sheets, Light theme, Reset all and the profile lift found four real issues and fixed them. The two five-option startup controls were replacing their labels with a `FittedBox` at 360 dp; they now use one shared `SettingsSelectTile` row plus the standard choice sheet, and a 360 dp widget test proves the labels keep the type scale. **Clear search history** cleared immediately while Privacy Centre asked for confirmation; it now uses the same destructive dialog and snackbar. S52 provider cards drew an opaque `Container` over their `InkWell`, so taps had no visible feedback; the card is now a `Material` with the ink above its surface. Privacy Centre said a local export existed but only offered a note, so a **Local library export** row now opens S84; account export and deletion remain visibly deferred. No settings entry moved onto Home: Home still feeds content only, and Settings is reached from the Profile menu. S80, S84 and S91 have no dedicated reference screenshot and are marked "no verified look", built from spec plus the shared kit; device captures for all re-checked surfaces are in `docs/BATCH_A2_STATE.md` and `docs/BATCH_A2_DEVICE_CHECKS.md`.

## D-TOK-86 - CR-46 device capture corrections

Capturing the CR-46 surfaces at 360 dp on the SM-A217F found five issues that the widget tests could not see. The new `SettingsSelectTile` still put the current value in a trailing slot, so the title truncated ("Default content…"); the value now lives in the subtitle as `value — detail` and the trailing slot holds only the chevron. Privacy Centre painted its counts as trailing text, squeezing "Library and custom lists" and "History and progress" into ellipses; the counts moved into the subtitles. The Light-theme text mapping turned the hero title, hero metadata and the quick-action labels dark while they sit on dark artwork, so those three call sites now pin white / `#C9C9C9`, independent of the theme. Finally, the hero's horizontal `PageView` scroll notifications were reaching Home's vertical scroll listener; after a few auto-rotations their page offset exceeded the hero limit and collapsed the dock while the page was still at the top. `_onScroll` now ignores every non-vertical notification, and a widget test proves two hero swipes do not collapse the dock while a real vertical scroll does. The provider grid also showed the CR-38 language suffix stranded after the first line of a wrapped title ("Midnight [English] / Signal"); the base title and suffix now render as one paragraph, and the measurement merges the ambient `DefaultTextStyle` so a theme font cannot paint wider than it measured. The suffix lands on the last line and the base ellipsizes only when the combined string cannot fit. `Motion and text size` replaces the ellipsized "Reduce motion and text scale" label.
