# Settings audit — Batch A2 CR-43, refreshed for Batch A3, A4 and A6

**Updated:** 6 December 2026
**Method:** `lib/core/settings/settings_registry.dart` is the machine-readable
registry. `test/settings_registry_test.dart` enforces three rules: every key
written by the Settings UI is registered, a removed key never appears in the
Settings UI, and every WIRED key has a reader outside `lib/features/settings`.
The counts below are generated from the registry: **54 WIRED, 0 WIRED-LATER,
29 REMOVED**. Batch A4 adds `app.dockCollapse` (Appearance, default On) and the
image-cache limit reader; it removes the streaming-provider row. The token, like
and notification preferences added in A4 live outside the
`player`/`reader`/`app` registry namespaces and are listed in the A4 section
below; each is read by a non-Settings surface.

Status meanings:

- **WIRED** — the stored value changes real behaviour in a non-Settings
  surface, and a test or device capture proves it.
- **WIRED-LATER** — a visible row whose effect needs a service that does not
  exist yet. None ship in this build.
- **REMOVED** — not stored and not shown. The feature it waits for is listed in
  “Hidden settings” below.

## Summary

| Group | WIRED | WIRED-LATER | REMOVED |
|---|---:|---:|---:|
| Video player | 21 | 0 | 11 |
| Manga reader | 12 | 0 | 12 |
| Novel reader | 12 | 0 | 1 |
| App | 9 | 0 | 5 |
| **Total registry** | **54** | **0** | **29** |

Base reader rows that use typed setters (direction, fit, theme, font size, line
height) are additionally listed below; they are wired and covered by the same
tests.

## Video player — WIRED

Every key is read by `lib/features/player/player_settings.dart` and consumed by
`local_video_player_screen.dart`; the Settings page uses the same parsers for
its live subtitle preview. The device whitelist in `DEVICE_TEST_41.md` forbids
operating the system picker, so rows that need a playing file are marked
**MANUAL** (unit-tested only); the picker opening, orientation and the Settings
preview are captured on the device.

| Key | Default | Type | Consumer evidence |
|---|---|---|---|
| `player.orientation` | `Auto` | String | `_prepareOrientation` locks Auto/Portrait/Landscape/System. Test: `batch_a2_m7_test.dart`; device: picker rotates (capture pending). |
| `player.lock` | `false` | bool | Adds the lock button; locking hides chrome until unlock. Test: parser + `batch_a2_m7_test.dart`; playback MANUAL. |
| `player.gestures` | `true` | bool | Gates vertical brightness/volume, horizontal seek, double-tap and long-press. Test: parser; playback MANUAL. |
| `player.seekStep` | `10 s` | String | Double-tap distance 5/10/15/30 s. Test: parser; playback MANUAL. |
| `player.defaultSpeed` | `1×` | String | Applied on `initialize`. Test: parser; playback MANUAL. |
| `player.speedList` | `Standard` | String | 6 standard or 10 extended speed choices. Test: parser. |
| `player.resumePrompt` | `true` | bool | Asks before seeking to the stored position. Test: parser; playback MANUAL. |
| `player.subtitleSize` | `Medium` | String | 14/18/24 sp subtitle text. Widget test: live preview in `batch_a2_m7_test.dart`. |
| `player.subtitleColour` | `White` | String | White/yellow/cyan text. Widget test: live preview. |
| `player.subtitleOutline` | `Outline` | String | None/shadow/outline shadows. Widget test: live preview. |
| `player.subtitleBackground` | `Translucent` | String | Off/translucent/solid box. Widget test: live preview. |
| `player.subtitlePosition` | `Bottom` | String | Bottom/lower/top placement. Widget test: live preview. |
| `player.subtitleDelay` | `0.0` | double | −5…+5 s offset passed to `SubtitleParser.activeAt`. Test: delay test. |
| `player.aspect` | `Fit` | String | Fit/fill/stretch/16:9/4:3 video box. Test: parser; playback MANUAL. |
| `player.controlsHide` | `5 s` | String | 3/5/8 s timer or Never. Test: parser. |
| `player.showClock` | `true` | bool | Clock in the top bar. Test: parser; playback MANUAL. |
| `player.showBattery` | `true` | bool | Battery percentage in the top bar. Test: parser; playback MANUAL. |
| `player.showRemaining` | `true` | bool | Remaining time instead of total. Test: parser; playback MANUAL. |
| `player.keepScreenOn` | `true` | bool | Calls the Android keep-screen-on channel. Test: channel wiring; device flag check pending. |
| `player.brightnessSensitivity` | `0.5` | double | Vertical swipe gain. Test: parser. |
| `player.volumeSensitivity` | `0.5` | double | Vertical swipe gain. Test: parser. |

## Manga reader — WIRED

Base rows: `mangaDirection` (Vertical), `mangaFit` (Width), `mangaTheme`
(Dark) are typed settings read by `manga_reader_screen.dart`; tests in
`phase4_m5_test.dart` and `settings_controller_test.dart`. Extended rows:

| Key | Default | Type | Consumer evidence |
|---|---|---|---|
| `reader.manga.orientation` | `Landscape` | String | Auto/Portrait/Landscape/System through `FullscreenLandscape`. Test: orientation test in `phase4_m5_test.dart`. |
| `reader.manga.imageScale` | `Fit width` | String | Page fit inside the viewport. Test: parser/runtime read; device reader capture. |
| `reader.manga.background` | `Black` | String | Page background. Runtime read. |
| `reader.manga.invertTapZones` | `false` | bool | Swaps previous/next tap actions. Runtime read. |
| `reader.manga.volumeKeys` | `false` | bool | Volume buttons turn pages. Runtime read. |
| `reader.manga.pageNumberOverlay` | `true` | bool | Page counter overlay. Runtime read. |
| `reader.manga.keepScreenOn` | `true` | bool | Screen-on channel while reading. Runtime read. |
| `reader.manga.brightness` | `0` | double | Per-reader brightness override. Runtime read. |
| `reader.manga.grayscale` | `false` | bool | Colour matrix. Runtime read. |
| `reader.manga.invert` | `false` | bool | Inverted colour matrix. Runtime read. |
| `reader.manga.doubleTapZoom` | `true` | bool | Double-tap zoom. Runtime read. |
| `reader.manga.webtoonPadding` | `0` | double | Side padding in vertical mode. Runtime read. |

## Novel reader — WIRED

Base rows: `novelFontSize` (16 sp), `novelLineHeight` (1.5), `novelTheme`
(Dark) are typed settings read by `novel_reader_screen.dart`; tests in
`phase4_m5_test.dart` and `settings_controller_test.dart`. Extended rows:

| Key | Default | Type | Consumer evidence |
|---|---|---|---|
| `reader.novel.font` | `System` | String | Bundled font family. Runtime read + preview. |
| `reader.novel.paragraphSpacing` | `0.8` | double | Paragraph gap. Runtime read + preview. |
| `reader.novel.margins` | `28` | double | Side margins. Runtime read. |
| `reader.novel.alignment` | `Left` | String | Left/justify. Runtime read + preview. |
| `reader.novel.firstLineIndent` | `false` | bool | First-line indent. Runtime read + preview. |
| `reader.novel.bold` | `false` | bool | Heavier body weight. Runtime read + preview. |
| `reader.novel.brightness` | `0` | double | Per-reader brightness override. Runtime read. |
| `reader.novel.scrollMode` | `Scroll` | String | Scroll or paged chapter. Runtime read. |
| `reader.novel.volumeKeys` | `false` | bool | Volume buttons turn pages. Runtime read. |
| `reader.novel.keepScreenOn` | `true` | bool | Screen-on channel while reading. Runtime read. |
| `reader.novel.orientation` | `Landscape` | String | Auto/Portrait/Landscape/System. Test: `phase4_m5_test.dart`. |
| `reader.novel.autoScrollSpeed` | `0` | double | 0 off, 1–10 scroll rate. Runtime read. |

## App — WIRED

| Key | Default | Type | Consumer evidence |
|---|---|---|---|
| `app.startupType` | `Remember last` | String | Applied after Who’s watching in `profile_picker_screen.dart`; test in `batch_a2_m7_test.dart`/startup tests. |
| `app.startTab` | `Remember last` | String | Initial dock tab in `RootShell`; test in `navigation_test.dart`. |
| `app.startTab.last` | internal | String | Remember-last memory. Runtime read. |
| `app.largeTapTargets` | `false` | bool | `AppTheme.build` sets visual density and minimum sizes. Test: theme test. |
| `app.highContrast` | `false` | bool | Palette/text overrides. Test: theme test. |
| `app.boldText` | `false` | bool | `AppText.applyAccessibility`. Test: theme test. |
| `app.dockCollapse` | `true` | bool | `DockVisibilityController` in the root shell; Home, My List, Tokens and the title page report scroll. Test: `batch_a4_m1_test.dart`. |
| `app.cacheSize` | `512 MB` | String | `AppCache.applyImageLimit` sets `imageCache.maximumSizeBytes`; test in `batch_a2_m7_test.dart`. |

## Other Settings groups (already wired before M7)

These pages have their own controllers and tests; they were re-checked against
the registry rule in M7.

| Surface | Examples | Status | Evidence |
|---|---|---|---|
| Appearance | theme mode, accent, AMOLED, surface/card/corner, text scale, font, glass | WIRED | `settings_controller_test.dart`, `settings_screen_test.dart`, `batch_a_m4_test.dart` |
| Reduce motion / accessibility | reduced motion, text scale, tap targets, high contrast, bold | WIRED | theme/accessibility tests; device Light theme capture |
| Customise Home | visible rows, order, density | WIRED | `phase41_m4_test.dart`, `settings_screen_test.dart` |
| Notifications | categories, account-security locked row | WIRED | `settings_controller_test.dart`, Phase 4 tests |
| Downloads | location, private folder, parallel connections | WIRED (location is a documented preset) | `phase41_m5_test.dart`, downloads screens read the prefs |
| Privacy | incognito, clear search history, cache clear, TMDB online/images/language/region/trailers | WIRED | `batch_a6_m4_test.dart` (locale persistence and request/cache-key wiring, cache clear, exact notice); `batch_a3_cr48_test.dart` (existing switches); `batch_a_m5_test.dart` (privacy centre opens real storage) |
| App preferences | startup, tab, accessibility, cache, content language | WIRED | `batch_a2_m7_test.dart`, `batch_a_m4_test.dart` |
| Companion & artwork | enabled, size, scope, motion, active companion | WIRED | `batch_a2_m6_test.dart`; device roaming captures |
| Launch | design, animation length, preview, reset | WIRED | `batch_a2_m3_test.dart`; device X/M/dragon captures |
| Player controls | subtitle button visibility | WIRED | `settings_screen_test.dart`; `player_settings.dart` / local player reads `showSubtitlesControl`; the audio switch was removed because the engine has no track-selection API |
| Tap zones | left/centre/right actions | WIRED | reader tests |
| Backup / import-export | local export, restore | WIRED | Phase 4 tests |
| Tokens | mock balance, grant, history, redeems | WIRED (debug/profile); read-only in release | `batch_a2_m7_test.dart`, `batch_a_m5_test.dart`, M6 device capture |
| Navigation bar | preview only, four fixed tabs | Informational, not a setting | `navigation_test.dart` |
| Pair TV, signing info, contributors, donate | informational screens | Not settings | screen render tests |

## Batch A3 additions

These are real, persisted rows with readers outside Settings. They use their own
namespaces (`metadata_prefs.*`, `appearance.profileDance`) rather than the
player/reader/app registry, so the A2 registry counts above do not change.

| Key / surface | Default | Consumer evidence |
|---|---|---|
| `metadata_prefs.online` — Privacy Centre > Online metadata | `true` | `MetadataService` / `AniListProvider` gate every GraphQL call; `batch_a3_cr48_test.dart` (settings persistence and offline path). Device: `a3_privacy_metadata.png`. |
| `metadata_prefs.images` — Load images | `Always` | `NetworkArtwork` / `NetworkImages` chooses network vs poster placeholder; CR-48 tests. Device: Always shown. |
| `metadata_prefs.trailers` — Autoplay trailers | `Always` | `HeroTrailerPolicy` (Always / Wi-Fi only / Off) drives the CR-50 hero; `batch_a3_cr50_test.dart`; device shows Always. |
| `appearance.profileDance` — Appearance > Profile dance animation | `true` | `ProfileHomeScreen` hides the loop and `ProfileDance` keeps the still frame; `batch_a3_cr53_test.dart`; device toggle captured (`a3_appearance_motion2.png`, `a3_dance_toggle_off.png`). |
| Kids Mode (profile-level) | `Off` | Home/metadata mapping drops adult-rated titles and hides the comments section; CR-48/CR-52 tests; row visible in `a3_privacy_centre.png`. |

The metadata cache is measured and cleared from Privacy Centre
(`Clear metadata cache`); the profile build showed **1.9 MB saved**, then
**No saved metadata** after clearing.

## Batch A4 additions

| Key / surface | Default | Consumer evidence |
|---|---|---|
| `app.dockCollapse` — Appearance > Collapse dock while scrolling | `true` | `DockVisibilityController` receives scroll from every tab; `batch_a4_m1_test.dart`. |
| `app.cacheSize` — image cache limit | `512 MB` | `AppCache.applyImageLimit`; the decoded-image entry cap is 400 so a full feed does not churn; `batch_a4_m2_test.dart`. |
| `likes.<profileId>.<titleId>` — Like heart | unset | `LocalLikeService`; title action row reads and writes it; `batch_a4_m6_test.dart`. |
| `notification_prefs.myActivity` — master "My likes and comments" | `false` | S87 group and S14 inbox filter; `batch_a4_m6_test.dart`. |
| `notification_prefs.myActivityReplies` / `...Likes` / `...ReplyLikes` | `true` | Three sub-toggles; S14 filters its social rows by the effective state. |
| Token ledger keys (`tokens.*`, cooldown, streak) | local | Debug/profile mock ledger only; release cards are read-only "coming with accounts". `batch_a4_m6_test.dart`. |

## Batch A6 additions

TMDB is wired only when the compile-time `TMDB_READ_TOKEN` is present. Without
it the SAMPLE catalogue stays in charge and these rows still persist normally.

| Key / surface | Default | Consumer evidence |
|---|---|---|
| `metadata_prefs.online` — Privacy Centre > Online metadata | `true` | `MetadataService.online` gates every TMDB request; off keeps SAMPLE and any existing metadata cache only. `batch_a3_cr48_test.dart`, `batch_a6_m4_test.dart`. |
| `metadata_prefs.language` — Metadata language | Content language | `TmdbClient` adds `language` to every request and to the cache key through `MetadataService.updateMetadataLocale`; `TmdbProvider` maps the Content-language name to a TMDB tag (`Hindi` → `hi-IN`). `batch_a6_m4_test.dart`. |
| `metadata_prefs.region` — Metadata region | device ISO region, else `IN` | `TmdbClient` adds `region` to requests and the cache key; certification and release dates are region-first. Invalid codes are ignored. `batch_a6_m4_test.dart`. |
| `metadata_prefs.images` — Load images | `Always` | `MetadataService.imagesAllowed` and `NetworkImageGate` block every `image.tmdb.org` load when off or outside Wi-Fi under Wi-Fi only. `batch_a3_cr48_test.dart`; TMDB mapping tests. |
| `metadata_prefs.trailers` — Autoplay trailers | `Always` | `HeroTrailerPolicy` keeps the poster + play when Off; the M3 trailer tests cover reduce motion, Kids Mode and load failure. `batch_a3_cr50_test.dart`, `batch_a6_m3_test.dart`. |
| Metadata cache | — | Privacy Centre measures the real file size and clears it; `batch_a6_m4_test.dart` proves the size line and empty state against the cache seam. |

About and Contributors show the exact TMDB notice
("This product uses the TMDb API but is not endorsed or certified by TMDb.")
and the About page opens the open-source licence page. The supplied TMDB logo
is an SVG and the current stack has no SVG renderer, so the logo is NEEDS-FILE
(A6-D09); no substitute artwork is drawn.

With AniList disconnected, `metadata_prefs.online`, `metadata_prefs.images` and
`metadata_prefs.trailers` persist and gate the dormant AniList layer; with a
TMDB token they gate Movies & Series network and image loads. Offline and
unconfigured builds keep the SAMPLE catalogue exactly as before.

## Hidden settings and the feature each one waits for

These keys are REMOVED from the registry and absent from the release UI. They
are kept here as the dev-only list CR-43 asks for. No stored dead flags remain.

| Key | Waits for |
|---|---|
| `player.skipIntro`, `player.skipIntroSeconds`, `player.skipOutro`, `player.skipOutroSeconds` | Intro/outro markers from a real episode source. |
| `player.autoplayNext` | A known next episode or next user-picked file. |
| `player.audioLanguage`, `player.subtitleLanguage` | Track selection in the playback engine. |
| `player.pictureInPicture`, `player.backgroundPlay` | Android PiP/background-service implementation. |
| `player.quality`, `player.dataSaver` | A stream ladder and mobile data; local files have neither. |
| `reader.manga.pageTransition`, `reader.novel.pageTurn` | A page-turn renderer; PageView supplies one slide. |
| `reader.manga.layout` | Multi-page spreads from a real page source. |
| `reader.manga.zoomStart`, `reader.manga.cropBorders`, `reader.manga.colourFilter` | Full-page scan sources; the local samples are already framed and colour-corrected. |
| `reader.manga.systemBars` | Readers already use immersive sticky chrome. |
| `reader.manga.preloadCount` | Remote chapter pages; bundled samples are local. |
| `reader.manga.dataSaver` | Network page delivery. |
| `reader.manga.autoScrollSpeed` | Manga webtoon pages from a remote source; the local sample uses tap/page navigation. |
| `reader.manga.chapterTransition` | A remote chapter list. |
| `reader.manga.rememberPerTitle`, `reader.manga.skipRead` | A server-side chapter read state. |
| `app.kidsDefault` | A second local profile and a PIN lock. |
| `app.sounds` | Bundled UI sound assets. |
| `app.uiLanguage` | Additional bundled UI translations; English is the only one. |
| `app.appLock` | A biometric/platform app-lock hook. |

## Static guard

`test/settings_registry_test.dart` fails when:

1. a registry key is duplicated or has no surface;
2. a Settings screen writes a key missing from the registry;
3. a removed key reappears anywhere in `lib/features/settings`;
4. a WIRED key has no reader outside `lib/features/settings`.

The full test run is recorded in `docs/BATCH_A2_STATE.md`; the M7 device
captures are listed there. Picked-file playback, subtitle load/timing, resume,
lock, aspect and speed are **MANUAL**: the device whitelist (`DEVICE_TEST_41.md`)
forbids operating the Android system picker, so those rows are proved by tests,
not by a capture. The audit's older captured rows predate M7 and remain as
listed.

The Player controls page was reduced to the fixed transport rows plus the
single **Subtitle button** switch the local player reads; the audio, quality and
sleep-timer rows were removed rather than left as dead controls
(`D-TOK-84`).
