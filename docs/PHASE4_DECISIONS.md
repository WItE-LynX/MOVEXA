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

## M3 — dock collapse, Senpai shell, polish

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D20 | The dock pill slides and fades into the fixed hamburger once Home scrolls past the 50% hero; any upward scroll or returning to the top restores it. Only the pill moves; the hamburger never leaves its corner. | CR-07. Keeping the menu fixed means the escape hatch is always in the same place. | `HomeScreen._onScroll`, `ShellDock.collapsed`. |
| P4-D21 | The bottom inset stays at 124 dp in both dock states. | CR-07 asks for a correct inset; changing it mid-scroll would jump the feed and fight the scroll position. | `AppSizes.shellBottomInset`. |
| P4-D22 | Dock labels are icon-only (`showLabels: false`), matching `D-TOK-33`. The old labels remain available for the S43 preview. | Locked decision D-TOK-33. | `ShellDock.showLabels`. |
| P4-D23 | The glass slider scales only the tint alpha around the CR-07 `0xB3` base (clamped 0.40–0.88) and keeps the 24 dp kit blur. Dock and switcher read it; reduce motion does not affect glass. | CR-13 asks for an intensity control without inventing a new blur. | `AppColors.glassTint`. |
| P4-D24 | Senpai is the last row of the hamburger popup, under a divider, and is pushed as a normal route. It is not a `ContentType` and never appears in Home rails or the type tabs. | CR-08. | `SectionSwitcher.onOpenSenpai`, `SenpaiScreen`. |
| P4-D25 | The Senpai shell shows four original placeholder cards: one Free, three “Unlock with tokens”. No roaming, touch reaction, idle animation or token spend exists. | CR-08 explicitly defers that logic. | `SenpaiScreen._slots`. |
| P4-D26 | The hero artwork drifts up to 24 dp horizontally against the page swipe, using a 1.06 scale inside a clip. 24 dp = 3 × the kit 8 dp spacing step `[DERIVED]`. Reduce motion removes it. | CR-13 subtle parallax. | `AppSizes.heroParallax`, `_HeroPage.parallax`. |
| P4-D27 | Only the Home hero and the detail header share a Hero tag (`home-hero-<id>`). Rail posters keep their existing tap transitions. Reduce motion passes no tag. | CR-13 shared element without duplicate tags when the same title appears in several rails. | `HomeScreen._openDetail`, `TitleDetailScreen.heroTag`. |
| P4-D28 | `SkeletonBox` adds one 900 ms shimmer sweep (`AppDurations.skeletonPulse`, `easeInOut`). Reduce motion renders the flat placeholder. | CR-13; 900 ms is the existing kit skeleton token. | `SkeletonBox`. |
| P4-D29 | Press feedback is a 120 ms 0.97 scale with an `easeOutBack` release on dock items, the hamburger, hero CTA and quick tiles. Haptics fire only when the new Appearance toggle is on. | CR-13 spring buttons and haptics. 120 ms is the kit press token. | `PressScale`, `AppHaptics`. |
| P4-D30 | Appearance gains a “Haptic feedback” switch (default on). Reduce motion remains the master switch for every decorative effect added in M3. | CR-13 requires each effect to be controllable. | `app_settings.dart`, `appearance_screen.dart`. |

## M4 — My List and the save sheet

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D31 | Schema 2 stores a nullable primary `status`, an ordered `statuses` list, `customLists` ids and `updatedAt` on every library entry. Schema-1 entries and schema-1 backups are read into the same model. | CR-09/CR-10 need multi-select and custom lists without losing Phase 3 data. | `library_models.dart`, `AppSettingsController.backupSchema`. |
| P4-D32 | `On hold` stays a legacy default list. It is offered in the save sheet so existing data can be edited, but it has no status chip on My List. | The CR-09 chip list omits it, yet schema-1 and the demo seed use it. Dropping it would lose a saved state. | `LibraryStatus.onHold`, `save_to_list_sheet.dart`. |
| P4-D33 | Custom lists are created, renamed and deleted from the My List three-dot menu; the save sheet can also create one. Deleting a list removes that membership only; a title with no other membership leaves My List and is not sent to the Recycle Bin. | CR-09/CR-10. The title itself was not deleted, so a bin entry would imply otherwise. | `deleteCustomList`, `my_list_screen.dart`. |
| P4-D34 | My List uses the 64 dp top pill with a 42 dp profile picture and a two-column grid at 0.51 aspect. Both sizes are `[DERIVED]` from the 48 dp tap target, the 36 dp kit avatar and the kit poster card. | CR-09 asks for a larger, modern top pill and a medium-large grid. | `AppSizes.listTopPillHeight`, `.listTopPillAvatar`, `.libraryGridAspect`. |
| P4-D35 | `All` is the union of default-list titles across the four types. Custom-only titles are hidden from All and appear only under their own list chip. A custom list chip pins its own type. | CR-09 scoping; merging custom lists would leak them across type tabs. | `_visibleEntries`. |
| P4-D36 | Six sorts: Recently saved (`addedAt`), Recently updated (`updatedAt`), A–Z, Rating, Release date and Progress (latest history progress). The sort sheet and list actions share one three-dot menu. | CR-09 asks for the six sort keys and one 3-dot entry point. | `_ListSort`, `_openOptions`. |
| P4-D37 | Saving is local only. The sheet writes through `setMemberships`, shows a 650 ms check beat, and removes the title when every box is cleared. | CR-10; no tracker or cloud write is in scope. | `showSaveToListSheet`. |

## M5 — fullscreen landscape for player and readers

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D38 | The app starts portrait-only. `FullscreenLandscape` asks for both landscape directions and `immersiveSticky`, then restores `portraitUp` and `edgeToEdge` on dispose. | CR-12: landscape only for the player/readers, portrait everywhere else. | `main.dart`, `fullscreen_landscape.dart`. |
| P4-D39 | The wrapper is applied to S30 Trailer (the only video player surface built in Phase 4) and to S34/S35. The real S31/S62 player, still Phase 9, will reuse the same wrapper. | CR-12 names the player and readers; no Phase 9 playback code is added early. | The three `FullscreenLandscape` wraps. |
| P4-D40 | Safe areas stay inside the child screens; the wrapper does not add padding. Landscape tests run at 844×390 with cutout padding and assert no overflow. | CR-12 safe-area requirement; the existing screens already use `SafeArea`. | `SafeArea` in each reader/trailer. |

## M6 — source-resolution and Senpai specs, reconciliation

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D41 | CR-11 is recorded as a deferred spec in `SPEC_V2\13_AUTO_SOURCE_RESOLUTION.md`: candidate model, hard filters, audio/dub/subtitle scoring, tie-breakers, fallback and acceptance criteria. No resolver, provider, scraper or network code is added and S16 stays a placeholder. | CR-11 asks for the requirement and data contract only. | `S16_Sources.md` §9. |
| P4-D42 | Source origin remains **Q-103 NEEDS-USER-DECISION**. The recommendation is licensed or user-provided sources only; a built-in third-party catalogue is explicitly not recommended. | Rights and store-policy risk; no provider ecosystem is in Phase 4. | `06_OPEN_QUESTIONS.md` Q-103. |
| P4-D43 | The Senpai spec in `S88_Senpai.md` now covers the companion model, free/token unlock, ownership, roaming bounds, touch reactions, idle animation, reduce motion, asset format and acceptance. The Phase 4 shell is unchanged. | CR-08 asks for the full spec without building the behaviour. | `SenpaiScreen`. |
| P4-D44 | Senpai v1 is shell-only. The roaming overlay never appears on the player, readers or other pushed routes, and reduce motion shows a static pose. | Q-112 recommendation; avoids covering playback and reading controls. | S88 §5/§6. |
| P4-D45 | Reconciliation keeps exactly four content types. Songs/Visuals are removed from S04, S05, S07, S14, S15, the design system colour table and the token-premium surface table; S66–S71 stay archived. | D-TOK-31 requires one consistent inventory. | The edited spec files. |
| P4-D46 | The question register is recounted to 110 tracked ids. Q-101 is locked (D-TOK-32); Q-102, Q-104 and Q-105 are ASKs; Q-103 is NEEDS-USER-DECISION; Q-106–Q-112 are deferred-feature questions. | The old summary still described Q-101 as a recommendation and omitted Q-105. | `06_OPEN_QUESTIONS.md` summary. |

## M7 — verification and report

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P4-D47 | Genre art gradients and the profile fallback/avatar colours moved from screen files into `AppColors`. There are now **zero raw hex colours outside `app_theme.dart`**. | M7 scan rule; CR-05/CR-14 should not add screen-local colour literals. | `AppColors.genreArtSets`, `.profileFallbackGradient`, `.profileAvatarPlaceholder`. |
| P4-D48 | `test/phase4_m7_test.dart` covers the CR-06 launcher/brand asset set at all densities and the CR-11 inert Sources placeholder. The suite is **101 tests**. | CR-06 is resource-level and CR-11 is spec-only, so both need a guard outside the screen tests. | The new test file. |
| P4-D49 | The build identity moves to `Phase 4`, stamp `2026-11-29 09:17`; version stays `0.1.0 (1)`. The debug APK is the verification artefact. | The About screen must prove which binary is installed; no version policy changed. | `lib/core/build_info.dart`. |
| P4-D50 | Visual capture is skipped because `adb devices` lists no device. The phone checklist is handed to the user instead of claiming screenshots. | R7 capture requires a connected, authorised device. | Run the checklist when a device is attached. |
