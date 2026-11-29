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

## Open items carried into M6

- **Q-113:** keep Profile lock gated (recommended) or build a local 4-digit PIN.
- **Q-114:** confirm the stats definition above.
- **Q-115:** confirm Settings moved into the Profile three-dot menu.
- Cover/avatar crop policy is not in the kit; centre-crop is used.
- Performance mode (CR-22) must also disable the S38 banner parallax; that
  wiring lands in M5.
