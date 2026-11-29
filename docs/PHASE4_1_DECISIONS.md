# Phase 4.1 decisions — implementation log

Companion to `docs/TUNE_LOG.md` (user overrides), `docs/PHASE4_1_DEPENDENCIES.md`
(new packages) and the spec's `00_DECISIONS_LOCKED.md`. This file records the
engineering choices made while implementing CR-15…CR-24 so the next phase can
see why the code looks the way it does.

## M1 — launch flow, Who's watching, Profile tab shell

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P41-D01 | A cold start always runs Splash → S37 Who's watching → shell. A warm resume in the same process skips both. | CR-15/CR-16; the phone test showed the old build going straight to Home. | `splash_screen.dart` `_runBootGate`, `_warmResumed`. |
| P41-D02 | Android 12+ uses the platform splash with a 240 dp `launch_mark.png` on the same black field as the in-app launch zoom. Pre-12 uses the launch background. | CR-15 asks for no white flash and a continuous logo size. | `values-v31`, `values-night-v31`, `launch_background.xml`. |
| P41-D03 | The S37 pill opens Who's watching from the Profile tab; choosing there returns to the Profile tab, and the back arrow cancels. At launch, choosing goes to Home. | CR-16 and D-TOK-44. | `ProfilePickerScreen.returnToProfile`, `_openWhoIsWatching`. |
| P41-D04 | S38 is a visual dashboard, not a settings list. Settings lives in the three-dot glass menu; there is no gear on the tab. | CR-17 and D-TOK-43. | `profile_home_screen.dart` `_openMenu`. |
| P41-D05 | The launch-route test drives `MovexaApp` instead of calling `app.main()` literally, because `SystemChrome.setPreferredOrientations` hangs the test platform channel. The same app root and route sequence are asserted. | CR-15 asks for a main() boot test without making the suite hang. | `test/launch_flow_test.dart`. |
| P41-D06 | Profile fields (name, bio, avatar path, cover path, Kids Mode) stay on the single local profile until S39 multi-profile exists. | CR-18 is the Phase 4.1 single-profile editor; D-TOK-45 puts Kids Mode here. | `app_settings.dart` profile keys. |

## M2 — Profile dashboard and Edit profile (CR-17/CR-18)

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P41-D07 | Profile stats are computed from the local library: My List = every saved title, In progress = primary `LibraryStatus.watching`, Completed = primary `LibraryStatus.completed`, across all four content types. Kids Mode excludes hidden titles from every count. | CR-17 and Q-114's recommended definition. `LibraryStatus` has no separate Reading value yet, so manga/novel reading uses Watching. | `profile_stats.dart`; add a Reading status later if Q-114 changes. |
| P41-D08 | Profile pictures use only `image_picker` and `path_provider`: the system photo picker resizes to 512 px (avatar) or 1440 px (cover) with JPEG q85, then the file is copied into app support storage. The heavier `image` package is not added; the circular avatar and 16:9 banner get centre-crop from `BoxFit.cover`. | CR-18 permits `image_picker`, forbids storage permission and uploads, and does not specify a crop UI. This keeps the dependency surface small. | `profile_image_service.dart`; swap in a crop UI or the `image` package if Q-113/crop policy changes. |
| P41-D09 | Replaced pictures are deleted from app storage on save; pictures picked then discarded are deleted on the discard path. A missing file only falls back to initials/misty cover. | Keeps local storage from growing without bound and keeps the fallback safe. | `deleteProfileImage`, `_save`, `_deleteUnsavedPicks`. |
| P41-D10 | Four mock titles carry `adultRated: true`: `static-bloom`, `midnight-transit`, `thornfield` and `ninth-door`. Kids Mode filters them at the catalogue/search/genre helpers and at each screen that builds a list (Home rails, My List, history, downloads, schedule, see-all, credits, Recycle Bin). Detail deep links show “Not available in Kids Mode”. | CR-18 asks for a testable flag and hiding “everywhere”. Central helpers plus screen guards cover both normal navigation and stale/deep-link paths. | `MediaTitle.adultRated`, `MockCatalogue.forType/search/forGenre`, the per-screen `profileKidsMode` checks. |
| P41-D11 | S38 motion: 0–24 dp banner parallax, 600 ms stat count-up and a 400 ms fade/translate stagger across banner, identity and stats. Reduce motion renders static values and skips the stagger. Haptics use the global toggle. | CR-17 and S38 §9.4. Values are `[DERIVED]` from the kit normal duration and the 8 dp spacing step. | `AppDurations.countUp`, `AppDurations.profileEntrance`, `_stagger`, `_scrollOffset`. |
| P41-D12 | S90 uses the kit filled fields (surface2, 14 dp radius) with the theme's focus ring, a 96 dp gradient-ring avatar, a 16:9 cover preview, live `n/24` and `n/160` counters, and the shared dialog style. No decorative route transition is added, so reduce motion needs no special path. | S90 §2/§5 and CR-18; the screen stays usable under reduce motion. | `edit_profile_screen.dart`. |
| P41-D13 | The profile menu keeps the existing glass bottom-sheet treatment but uses a `Material` surface under the ListTiles so ink and tile backgrounds paint correctly. | Flutter asserts when a ListTile sits under a decorated box with a colour; the menu must not throw in tests or on device. | `profile_home_screen.dart` `_openMenu`. |

## M3 — Home hero ratio and dock/hamburger glass (CR-19/CR-20)

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P41-D14 | The hero keeps the Phase 4 50% height and top-of-screen position. The artwork is now always wrapped in `ClipRect` + `Transform.scale(1.12)`, with the existing 24 dp parallax translated inside the clip. | CR-19 asks for cover fit with 8–15% extra zoom plus the parallax; applying the zoom on the static path too removes the size jump between pages. | `AppSizes.heroArtworkZoom`, `_HeroPage` in `hero_carousel.dart`. |
| P41-D15 | Dock and hamburger use `dockGlassTint` (31% at 100%), blur 14, a 16% white border, a 16%→2% top highlight and a soft shadow. Each surface has exactly one `BackdropFilter` inside a `RepaintBoundary`. | CR-20's 25–35% tint / 12–16 blur / 16% border band. The previous 70% tint and 24 blur did not read as glass on the phone. | `AppColors.dockGlassTint`, `dockGlassBlur`, `dockGlassBorder`, `_DockPillGlass`. |
| P41-D16 | Glass intensity now ranges 0–140%; 0 is Off and swaps the blur for a 30% tinted surface. The section popup uses the same tint/blur so the Off state is consistent. | CR-20 keeps the existing slider and asks for an Off fallback. | `setGlassIntensity` clamp, Appearance slider, `section_switcher.dart`. |

## M4 — My List visual polish (CR-21)

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P41-D17 | The top pill is a glass surface built from the CR-20 tint, border, highlight and shadow, with the profile initials in the avatar. It deliberately has no `BackdropFilter` because the pill sits on the flat page background; a blur would cost a layer and show nothing. | CR-21 asks for a glass header; CR-22 asks to cut backdrop filters. The tint/border/highlight still read as glass over the radial accent glow. | `_GlassHeader` in `my_list_screen.dart`. |
| P41-D18 | Type and status chips share a `_SlidingChipBar`: one measured accent pill slides behind the selected chip with the kit fast duration. Measurement happens post-frame from `GlobalKey`s, so variable-width labels and horizontal scrolling both work. Reduce motion / animation Off uses `Duration.zero`. | CR-21's animated sliding indicator, without hard-coded chip widths. | `_SlidingChipBar`, `AppDurations.fast`. |
| P41-D19 | Saved posters use a 14 dp card radius, a stronger bottom scrim, a bookmark badge, a rating badge, a status pill and a 34 dp progress ring (4 dp track derived to 3.2 dp). Cards use `PressScale` and a 500 ms fade/translate entrance with a 5% per-card stagger (capped at 40%). | CR-21's gradient scrim, saved badge, progress ring and staggered press/entrance. 500 ms = kit slow 380 + press 120. | `_SavedPoster`, `_ProgressRing`, `AppDurations.listEntrance`. |
| P41-D20 | The first My List build shows a 6-card shimmer grid for the existing 220 ms `LocalLoader` convention, then the real grid. Reduce motion skips the gate and the entrance. | CR-21 asks for shimmer loading; the data is local and synchronous, so the gate is explicitly the app's established local-loader convention, not a network wait. | `_MyListSkeleton`, `AppDurations.listSkeletonHold`, `_gridReady`. |
| P41-D21 | The sort sheet is the shared `showAppSheet` with `glass: true`: one blur in a `RepaintBoundary`, a readable 88% surface tint, glass sort tiles in a two-column wrap, and a transparent `Material` under the ListTiles. Other sheets keep the opaque surface. | CR-21's glass sort sheet; the `Material` fixes Flutter's "ListTile under DecoratedBox" assertion (same fix as P41-D13). | `showAppSheet(glass:)`, `_openOptions`. |
| P41-D22 | Empty states use three fanned gradient poster cards with a bookmark glyph, the existing title/message copy and the Clear search action. | CR-21's designed empty states without changing any filter rule or copy. | `_EmptyState`, `_EmptyPoster`. |

## M5 — Performance and APK size (CR-22/CR-23)

| ID | Decision | Why | Revert / revisit |
|---|---|---|---|
| P41-D23 | `PerformanceMode` is a persisted Appearance setting with Auto / On / Off (default Auto). On is the only state that changes effects: dock, hamburger and section-popup blur halve from 14 to 7; hero parallax, the auto-rotation timer, the S38 banner parallax/count-up/entrance, My List skeleton/entrance and SkeletonBox shimmer are skipped. Off is the normal build. | CR-22 asks for Auto/On/Off and lists blur, parallax, shimmer and Ken Burns. Reduce motion remains an accessibility override in every state. | `AppSettingsController.performanceMode`, `glassBlurScale`, `ambientMotionEnabled`, `shimmerEnabled`, `kenBurnsActive`; `appearance_screen.dart`. |
| P41-D24 | Picked cover/avatar files are decoded with `cacheWidth`: cover clamped to the physical screen width (320–1440 px), avatar clamped to 96–512 px, instead of always decoding the stored 1440/512 px file. | CR-22's full-resolution decode candidate; the files are already downscaled on import, so this only removes the last oversize decode on small screens. | `profile_home_screen.dart`, `edit_profile_screen.dart` `Image.file(cacheWidth:)`. |
| P41-D25 | The performance audit found the debug APK contains 27.6 MB of zip holes from incremental `zipflinger` packaging. The Phase 3→4 byte comparison was therefore not a content measurement; the report uses a clean build plus the release split-per-ABI builds. | CR-23 asks why the APK did not grow. The 20 background JPEGs (4,508,836 B), `logo.png` (84,002 B) and launcher mipmaps are all present in the APK; genre art is painted in code, so it has no asset bytes. | `build_logs/apk_audit_before.txt`, `docs/PERFORMANCE_AND_SIZE_REPORT.md`. |
| P41-D26 | `HeroCarousel` no longer wraps the whole `PageView` in an `AnimatedBuilder`. Each page listens to the `PageController` only around its artwork, so a page swipe rebuilds the clipped artwork transform instead of the PageView, title, gradients and button. | CR-22's whole-subtree rebuild candidate; the visual parallax is unchanged. | `hero_carousel.dart` `_HeroPage`. |

## User answers (29 November 2026)

| ID | Answer | Effect |
|---|---|---|
| Q-113 | Profile lock stays gated; no PIN now. | S90 keeps the gated info state; no PIN storage or UI is added. |
| Q-114 | Stats definition confirmed: My List = all saved; In progress = Watching or Reading; Completed = Completed; Kids Mode hidden titles excluded. | `profile_stats.dart` matches. `LibraryStatus` has no separate Reading value yet, so manga/novel reading still maps to Watching. |
| Q-115 | Settings lives in the Profile three-dot menu; confirmed. | No gear on the Profile tab; D-TOK-43 stands. |
| Q-116 | Centre-crop for cover and avatar accepted for now. | No crop UI is added; `BoxFit.cover` stands. |
| Q-117 | Stays open until the device test. | Dock tint/blur is judged over bright and dark posters on the phone; log any change in `docs/TUNE_LOG.md`. |

## Carried into M6

- No Android device or emulator is attached in this session, so the CR-22
  before/after gfxinfo/meminfo tables and the CR-24 captures are
  UNVERIFIED-ON-DEVICE. The profile APK is built and ready to install.
