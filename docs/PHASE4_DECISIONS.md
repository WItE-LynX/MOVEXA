# Phase 4 decisions — implementation log

Companion to `docs/TUNE_LOG.md` (user overrides) and the spec's
`00_DECISIONS_LOCKED.md` (locked product decisions). This file records the
engineering choices made while implementing CR-01…CR-14 so the next phase can
see why the code looks the way it does.

## M1 — launch, brand, Who's watching, rotating background

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D01 | Cold start goes Splash → Who's watching. Onboarding and the login screen are not shown before S37. A returning selected profile goes straight to Home. | CR-01/CR-02; the launch animation must land on S37. | `splash_screen.dart` `_runBootGate`. |
| P4-D02 | The launch zoom runs for the 1600 ms kit splash hold with `easeInCubic`; the X mark scales from 1.0 to 2.9 and fades after 42% of the hold. | CR-01 asks for 1.2–1.8 s and the kit splash is 1600 ms. Scaling past the screen reads as “into itself”. | `AppDurations.launchZoom`, the `Interval`s in `splash_screen.dart`. |
| P4-D03 | Reduce motion, the launch-animation toggle, or a warm resume replace the zoom with a plain fade (or no replay). | CR-01/CR-13; a resume must not replay the cold-start animation. | `_warmResumed` in `splash_screen.dart`. |
| P4-D04 | S37 shows exactly one normal guest profile (“You”) plus Add. Log in sits directly under the tiles and opens a “Not configured” gate. Kids Mode is removed. Manage profiles stays as a gated pill. | CR-02; login is not implemented in Phase 4 and guests must continue. | `profile_picker_screen.dart`. |
| P4-D05 | The S37 top picture is a rotating set of 20 user-provided pictures. The folder actually holds 30; the twenty largest were bundled and the ten smallest are listed in `docs/ASSET_INDEX.md`. | CR-14 budget is 20 files / 25 MB. The set is 4.3 MB. | `profileBackgroundAssets`, `docs/PROFILE_BACKGROUND_MANIFEST.json`. |
| P4-D06 | Rotation uses a shuffled bag with a random first item and no immediate repeat across cycle boundaries. Interval is the 5 s kit hero rotation; crossfade is 700 ms `easeInOut`. | CR-14 allows the kit hero interval; 700 ms is inside the 600–900 ms band. | `ProfileBackgroundSequence`, `AppDurations.backgroundCrossfade`. |
| P4-D07 | Ken Burns is a 4 s, 6% scale drift alternating corner alignment. It is on by default and has its own toggle. Reduce motion or “Rotating background” off gives one static picture. | CR-14 asks for a gentle default-on drift with a toggle and a static reduce-motion path. Four seconds ends before the next 5 s swap, so the screen still settles when idle. | `RotatingProfileBackground`. |
| P4-D08 | The rotation timer stops when `TickerMode` is off or the app is not resumed. Only the current and next picture are decoded; preload uses `ResizeImage` at screen width (clamped 360–1440 px). Corrupt files are marked bad and skipped. | CR-14 lifecycle, memory and robustness requirements. | `_syncTimer`, `_preloadNext`, `_markBad`. |
| P4-D09 | The supplied X (`icon3_art_1024.png`) becomes `assets/branding/logo.png`, the Android legacy/round/adaptive/monochrome icon set, the splash mark and the Home top-left mark. | CR-06. The X is the user's selected design. | Replace `assets/branding/logo.png` and regenerate mipmaps. |
| P4-D10 | The icon is trimmed to its red brushstroke, padded 8%, and placed on the kit `#0B0B0F` field. The monochrome layer keeps red-dominant pixels as white. | The source has a white field and white margins; a raw copy would show a white square. | `ASSET_INDEX.md` and the generator notes. |
| P4-D11 | Phase 4 appearance state (`rotatingBackground`, `kenBurns`, `launchAnimation`, `glassIntensity`, `animationStyle`) is stored now and surfaced under Settings > Appearance, even though the full CR-13 polish lands in M3. | CR-14 requires a user toggle; CR-13 requires the controls to exist. | `app_settings.dart`, `appearance_screen.dart`. |
| P4-D12 | The S37 background fade is a four-stop vertical gradient (transparent → transparent at 34% → pure black at 58% → pure black). | CR-02 asks for a top-half picture that melts into pure black with no edge line. | `profile-background-fade` in `profile_picker_screen.dart`. |

## M2 ? Home hero, rail catalogue, Genres

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D13 | Home has a 13-rail catalogue per content type in `lib/core/content/rail_catalogue.dart`. Ids are the persistence keys and never change. | CR-04 asks for at least 12 configurable rails per type. | Add or remove entries in `_catalogue`. |
| P4-D14 | Rail order and visibility are stored per content type (`home_rows_prefs.<type>.order` / `.hidden`). Phase 3's single five-row order migrates into Movies & Series only; the other types start from the catalogue. | CR-04; a user editing Anime must not disturb Movies. | `AppSettingsController._normalizeAllHomeRows`. |
| P4-D15 | The hero is exactly 50% of the screen height, starts at the very top behind the transparent status bar and the Home top bar, and keeps the page dots inside its lower edge. Quick tiles follow with no gap. | CR-03. The old 416 dp hero plus a separate 36 dp dots band left a black strip and a seam. | `AppSizes.heroHeightFraction`, `HeroCarousel`. |
| P4-D16 | The hero's top overlay is a black fade for status-bar legibility; the bottom overlay ends on `palette.bg` instead of a fixed black. | CR-03 asks for soft top/bottom fades with no line, and AMOLED must stay pure black. | The two `LinearGradient`s in `hero_carousel.dart`. |
| P4-D17 | Genres is a two-column image-tile grid. Each content type has a four-colour original art set, cycled by tile index; `Artwork.colors` is the drop-in point for owned genre images later. Tile aspect is 1.25. | CR-05 asks for many genres, two columns and per-type art. 1.25 is derived from the 2-column phone width and the kit poster tile. | `GenresScreen._artSets`, `childAspectRatio`. |
| P4-D18 | Genre metadata was extended so the screen has many tiles: Anime 15, Movies & Series 13, Manga 13, Novels 12. All labels are original and local. | CR-05 "many genres"; the Phase 3 mock had only 6?9 per type. | `MockCatalogue` `genres:` lists. |
| P4-D19 | Customise Home owns a content-type selector that changes only the editor. It lists all 13 rails, reorders with the shared order list and refuses to hide the last visible rail. | CR-04; switching the editor must not change the Home tab behind it. | `CustomiseHomeScreen`. |

## M3?M6

Filled in as each milestone lands.
