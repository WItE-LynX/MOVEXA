# MOVEXA Phase 2 plan — Design system V2 and shell

**Status:** complete; see `docs/PHASE2_REPORT.md`.
**Date:** 27 November 2026.
**Work copy:** `D:\MOVEXA\app`.
**Spec:** `D:\MOVEXA\SPEC_V2` (read-only except the three decision files).
**Kit handoff:** `D:\MOVEXA\MOVEXA_HANDOFF` (read-only).

---

## 1. What Phase 2 is

`07_PHASE_PLAN_V2.md` §3 defines Phase 2 as **Design system V2 and shell**. It is the rework of the
Phase 1 shell, navigation, Home and Settings to match the merged spec, plus the new settings
screens S85–S87. It is **not** a content phase: Home still uses the local mock catalogue, and no
player, reader, account, backend or token surface is built.

The phase is split into six commits:

1. Theme tokens and shared components.
2. Splash, boot error and five-tab shell.
3. Home top bar, drawer and Watch List.
4. Settings root and S41–S49 alignment.
5. S85–S87.
6. Tests, scans and Phase 2 report.

---

## 2. Screens and dialogs in scope

| Screen | Phase 2 work |
|---|---|
| S01 Splash | Real placeholder lockup, tagline, 1600 ms hold, 1100 ms loader, reduced-motion static state, boot-gate routing. |
| S03 Boot error | Generic error, Try again, optional non-PII reference, retry-in-progress state. |
| S04 Home | Symbol-only top bar with Search / Notifications / Chat, hide-on-scroll, six-section drawer, fixed Watch List below the hero, quick actions and rows. |
| S37 Profile picker | Local-profile shell: one default local profile, Kids Mode entry, locked/add-profile placeholders; no account, PIN or Premium logic yet. |
| S40 Settings | Six grouped sections, search, immediate save, per-section Reset where a section owns state, new S85/S86/S87 rows, gated service rows retained. |
| S41 Appearance | Theme, eight accents, bundled fonts, reduced motion, companion/artwork shortcuts, English-only note, reset. |
| S42 App face | Placeholder icon/splash/banner previews, confirmation, no native icon switch, no animation. |
| S43 Navigation bar | Five fixed protected tabs, live preview, no hide/reorder, glass style retained as a static solid surface. |
| S44 Customise Home | Fixed hero + Watch List, reorder/hide the five recommendation rows, reset. |
| S45 Poster cards | Keep kit style and label switches; verify 3-column geometry. |
| S46 Player controls editor | Minimum set play/pause + seek + back, subtitles/audio, quality in overflow, no Cast, reset. |
| S47 Reader settings | Keep kit manga/novel defaults and reset. |
| S48 Tap zones | Approved reader actions only: previous page, next page, toggle controls; no unassigned zone. |
| S49 Download location | Default `Download/MOVEXA`, profile ownership note, privacy toggle, free-space placeholder, reset. |
| S85 Companion and artwork | Independent toggles, preview placeholder, reduced-motion note. |
| S86 Accessibility | Reduced motion, platform text-scale preview, high-contrast note, screen-reader hints, captions link. |
| S87 Notification settings | Nine local categories, defaults, permission banner, Account & Security locked on, no quiet hours. |

Dialogs and overlays in scope:

- Settings reset confirmation.
- App-face confirmation.
- S37 locked/add-profile information dialog.
- Home media info and list-status sheets already delivered in Phase 1.
- Drawer, not a dialog.

---

## 3. Files expected to change

**Theme and shared UI**

- `lib/core/theme/app_theme.dart` — one token source: colours, type, spacing, radii, component
  sizes, opacity, motion curves/durations, elevation.
- `lib/core/ui/settings_widgets.dart` — fixed-row list variant, section reset action, tokenised
  geometry.
- `lib/core/ui/state_views.dart`, `app_dialog.dart`, `app_sheet.dart`, `poster_card.dart` — token
  cleanup only.

**Navigation and settings state**

- `lib/core/navigation/app_route.dart` — add S85–S87, five dock tabs including Profile, edges.
- `lib/core/navigation/root_shell.dart` — fixed five-tab dock, Profile tab, no Material
  `NavigationBar`.
- `lib/core/navigation/app_navigator.dart` — route the new screens.
- `lib/core/settings/app_settings.dart` — fixed dock, Watch List row, companion/artwork,
  accessibility and notification state, resets.

**Screens**

- `lib/app.dart`, `lib/main.dart` — splash as the first route.
- New `lib/features/startup/splash_screen.dart`, `boot_error_screen.dart`.
- New `lib/features/profiles/profile_picker_screen.dart`.
- `lib/features/home/home_screen.dart` and `lib/features/home/widgets/*` — top bar, drawer, Watch
  List, remove mode chips, six-section switching.
- `lib/features/home/data/mock_home_repository.dart` — add Watch List fixtures and section labels.
- `lib/features/settings/settings_screen.dart` — six groups and new rows.
- `lib/features/settings/appearance_screen.dart`, `app_face_screen.dart`,
  `navigation_bar_screen.dart`, `customise_home_screen.dart`, `player_controls_screen.dart`,
  `tap_zones_screen.dart`, `download_location_screen.dart`.
- New `lib/features/settings/companion_artwork_screen.dart`,
  `accessibility_screen.dart`, `notification_settings_screen.dart`.

**Tests and docs**

- `test/*` — update shell/route/settings tests; add tests for S01, S03, S37, S85, S86, S87, the
  five-tab dock, the drawer, Watch List and each new gate.
- `docs/PHASE2_DECISIONS.md`, `docs/PHASE2_REPORT.md`.

---

## 4. Explicitly out of scope

- Token balance, ledger, Premium state, S74 and the Settings token row. They belong to Phase 6
  (DEV-ONLY mock) and Phase 7 (real backend). Phase 2 shows no token number anywhere.
- S02 onboarding, S05/S06 content, S38/S39 full profile management, S77 account, S80 privacy,
  S84 import/export.
- Songs and Visuals content (Phase 4). The drawer lists them with a “Coming in a later phase”
  notice; no fake catalogue is created.
- Chat, shared watchlists, account deletion/export. Chat is a top-bar action that opens the S72
  stub; the feature remains deferred.
- Player, readers, downloads, sources, trackers, TV, Cast, notifications delivery.
- Network, Firebase, backend, Google login, secrets, keystores.
- Native icon-channel switching and final brand art.

---

## 5. Build order and acceptance

1. **Theme.** Tokens match `04_DESIGN_SYSTEM_V2.md`; no raw hex, type size or radius outside the
   theme layer.
2. **Shell.** Dock is 367 × 54.9 dp with five protected tabs; page inset 28 dp; top bar 56 dp;
   drawer has six sections; top bar hides on scroll down and returns on scroll up.
3. **Home.** Watch List sits directly below the hero; See All opens S08; no mode chips; rows follow
   the fixed default order.
4. **Settings.** Six groups; immediate save; scoped Reset; S85–S87 reachable; gated services show
   “Not configured”.
5. **Verify.** `flutter analyze` 0 issues; all tests pass; debug APK builds; scans clean.

No numeric value is invented. Where the kit has no value, the nearest kit component is used and
logged in `docs/PHASE2_DECISIONS.md`; where even that is unsafe (companion art), the visual is
deferred rather than guessed.
