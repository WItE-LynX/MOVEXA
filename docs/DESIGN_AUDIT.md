# CR-32 design audit

Batch A, milestone M3. Audit performed on the 390 × 844 and 360 × 640 widget
layouts plus the reference screenshots indexed in
`docs/VISUAL_REFERENCE_RULES.md`. Device screenshots are captured in STEP 3;
anything not yet seen on the SM-A217F is marked UNVERIFIED-ON-DEVICE there, not
here.

## 1. Shared blocks

| Block | Location | Contract |
|---|---|---|
| Page scaffold | `lib/core/ui/page_scaffold.dart` → `AppPageScaffold` | Safe area, one 56 dp back/title header, optional 72 dp subtitle header, optional large title, `bottomBar`, `actions`, standard page inset, one-shot entrance |
| Section header | `AppSectionHeader` (same file); `SectionHeader` delegates | 22 sp title, 13 sp accent See All with 48 dp tap target, one 16 dp bottom rhythm |
| Settings page | `SettingsPage` in `settings_widgets.dart` | AppPageScaffold + search-free section cards + optional reset |
| Section label / card / tile / segmented / choice / switch / reset | `settings_widgets.dart` | 20 dp card radius (scaled), 66 dp icon gutter, accent selected state, press scale, confirmation for resets |
| List tile / poster / grid / library row / chips / heading / skeleton | `content_widgets.dart` | Poster corner follows `AppShapes.posterScale`; library row follows radius scale |
| Sheet / dialog | `app_sheet.dart` / `app_dialog.dart` | One themed bottom-sheet shape and one confirmation dialog |
| Empty / loading / error | `state_views.dart` | `AppEmptyView`, `AppLoadingView`, `AppErrorView`, `SkeletonBox` with shimmer only when motion allows |
| Pull to refresh | `AppRefreshIndicator` | Accent spinner on the themed surface; platform gesture unchanged |
| Press feedback | `press_scale.dart` → `PressScale`, `AppHaptics` | 0.96–0.97 scale on pointer down, skipped by reduce motion / Animation Off, haptics behind the Appearance toggle |

## 2. Header and spacing decisions

- Standard pages: `AppPageScaffold`. Header is 56 dp, title 18 sp/w700,
  back arrow 24 dp with a 48 dp target, body starts under the app bar and uses
  `pageInset` (20 dp) horizontally. Scrolling lists own their bottom padding
  (`x8`) so the last row clears the dock.
- Index pages that benefit from a large title use `largeTitle: true`
  (Settings). Every other page keeps the compact header so the content starts
  at the same y.
- Immersive exceptions keep full-bleed chrome by design: Home (hero under the
  status bar), My List (floating glass header), Search (dock tab), Profile
  picker (artwork), manga/novel readers, trailer, splash and onboarding.
- Sheets use the theme's top radius; dialogs use the dialog radius. Neither
  screen draws its own shape.
- Back behaviour: every AppPageScaffold page pops through the shared back
  button; detail keeps its back key and Kids Mode blocking; Android system
  back is unchanged.

## 3. Screen-by-screen retrofit

| Screen | Previous issue | M3 change |
|---|---|---|
| S01 Splash | Own full-screen marker | Exception: launch animation owns the surface |
| S02 Onboarding | Own pager chrome | Exception: pager + artwork |
| S03 Boot error | Ad-hoc centred column | AppPageScaffold, shared error block |
| S04 Home | Custom hero/dock rhythm | Dock-tab exception; shared section headers, skeleton, `AppRefreshIndicator`, press scale |
| S05 Search | Own top row | Dock-tab exception; shared chips, list skeleton, empty state, filter sheet |
| S06 My List | Floating header | Dock-tab exception; glass header follows theme tint, shared grid/rows and skeleton |
| S07 Downloads | Ad-hoc header/spacing | AppPageScaffold, empty state, list rows, safe bottom padding |
| S08 History | Ad-hoc header/spacing | AppPageScaffold, empty state, filter chips |
| S09 Schedule | Ad-hoc header | AppPageScaffold, shared section labels and cards |
| S10 Genres | Ad-hoc header + grid | AppPageScaffold, shared chips, poster grid, empty state |
| S11 See All | Ad-hoc header + filters | AppPageScaffold, shared filter sheet, grid, empty/error states |
| S12 Person | Ad-hoc header | AppPageScaffold, shared poster grid |
| S13 Lists hub | Ad-hoc header | AppPageScaffold, shared cards and empty state |
| S14 Notifications | Placeholder route | Route stub on AppPageScaffold |
| S29 Title detail | Custom hero header | Hero exception; shared back key, Kids Mode block, rails, press feedback |
| S30 Trailer | Full-bleed stage | Exception: immersive video stage |
| S34/S35 Readers | Custom chrome, fixed insets | Exception: reader chrome; F2/F3 insets retained |
| S36 Chapter downloads | Ad-hoc header | AppPageScaffold, shared list rows and empty state |
| S37 Profile picker | Artwork-driven layout | Exception: full-bleed background, CR-26 spacing |
| S38 Profile tab | Banner + identity | Dock-tab exception; CR-31 lift, shared cards |
| S39 Edit profile | Ad-hoc header/form | AppPageScaffold, shared fields and actions |
| S40 Settings | Ad-hoc header/list | AppPageScaffold large title, search, section icons, cards, reset |
| S41 Appearance | Mixed cards | AppPageScaffold via SettingsPage, live preview, shared segmented/switch |
| S42 App face | Mixed cards | SettingsPage |
| S43 Navigation bar | Mixed cards | SettingsPage |
| S44 Customise Home | Mixed rows | SettingsPage, shared reorder rows |
| S45 Poster cards | Mixed cards | SettingsPage |
| S46 Player controls | Mixed cards | SettingsPage |
| S47 Reader settings | Mixed cards | SettingsPage |
| S48 Tap zones | Preview + cards | SettingsPage |
| S49 Download location | Mixed rows | SettingsPage |
| S50 Torrent settings | Mixed rows | SettingsPage |
| S51 Tracker settings | Ad-hoc header | AppPageScaffold, shared rows |
| S52 Streaming services | Ad-hoc grid | AppPageScaffold, shared provider grid |
| S53 Discord | Ad-hoc header | AppPageScaffold |
| S54 Backup | Ad-hoc header | AppPageScaffold, shared cards and confirmation |
| S55 Contributors | Ad-hoc header | AppPageScaffold, shared list rows |
| S56 Donate | Ad-hoc header | AppPageScaffold |
| S57 Pair a TV | Ad-hoc header | AppPageScaffold |
| S74/S77/S80/S84 | Route stubs | AppPageScaffold route stub |
| S85 Companion & artwork | Mixed cards | SettingsPage |
| S86 Accessibility | Mixed cards | SettingsPage |
| S87 Notification settings | Mixed cards | SettingsPage |
| S88 Senpai | Ad-hoc header | AppPageScaffold, shared cards |
| S90 Edit profile | Ad-hoc header | AppPageScaffold |
| S91 Streaming provider | New page | AppPageScaffold, shared filter sheet/grid, loading/empty/error |
| Signing info | Ad-hoc header | AppPageScaffold |
| Service gate | Bare message | AppPageScaffold + shared empty state |

## 4. Effects and governance

- Page entrance: 6 dp rise + fade, one 240 ms pass, skipped for reduce motion,
  scaled by Animation level (Off / Subtle / Normal / Expressive).
- Press feedback: dock items, segmented controls, provider tiles and shared
  cards use `PressScale`; haptics fire only when the Appearance toggle is on
  and motion is not disabled.
- Shared element: Home poster → detail hero already uses the hero tag; the
  detail page accepts the tag on every entry route.
- Staggered entrance: Profile tab identity and My List cards retain their
  staggered controllers, both duration-scaled.
- Skeleton: Home, Search, My List and the provider page use `SkeletonBox`;
  shimmer runs only when `shimmerEnabled` (motion on, Performance off).
- Pull to refresh: Home uses `AppRefreshIndicator`; the platform gesture and
  scroll physics are unchanged.
- Scroll-linked: dock collapse, hero parallax and glass header remain, all
  disabled by reduce motion or Performance mode.
- Performance mode: halves dock/section-switcher blur and disables parallax,
  shimmer and Ken Burns. Animation Off additionally freezes the entries.

## 5. Known exceptions and gaps

- The dock tabs (Home, Search, My List, Profile picker) keep custom headers
  because their content is full-bleed; their spacing follows the same tokens
  but not the AppBar height.
- Readers, trailer, splash and onboarding are intentionally immersive.
- Light-theme contrast is covered by `test/batch_a_m3_test.dart` at the token
  level. Screen-level light screenshots are captured in STEP 3.
- Any screen whose visual result still needs a human look is listed in
  `docs/BATCH_A_DEVICE_CHECKS.md` as MANUAL.
