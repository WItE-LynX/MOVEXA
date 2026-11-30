# Batch A — plan

**Date:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Baseline:** `phase4.1-baseline` on `a658589`; STEP 0 commit `cb0e435`.
**Rule:** local, offline and account-free first. No secret, keystore, `key.properties`,
network call, downloaded asset or third-party artwork.

---

## 1. What remains

The Phase 4.1 route audit and the screen register give the remaining inventory. Every
implemented route was re-checked against the running app and its tests; earlier DONE
flags are not trusted.

### 1.1 (A) Build now — no account, backend, provider, source, TV, Cast, Discord, AniList or payment

| Area | Remaining work | Milestone |
|---|---|---|
| Launch | CR-25 launch animation V2: two-stroke X fuse, glow, shake, haptic, Full / Short / Off, reduce-motion, warm-resume skip | M1 |
| Who's watching | CR-26 spacing, title/tagline, login pill, all user backgrounds, profile avatar/name on cold start | M1 |
| Home | CR-27 Home order, Streaming services row, See All and provider pages; CR-28 local Continue Watching store; CR-29 nine rails and the shared filter sheet; CR-30 content language and poster badges | M2 |
| Profile | CR-31 lift the identity block 4–6 % of screen height without touching the banner | M3 |
| Design | CR-32 `docs/DESIGN_AUDIT.md`, shared page scaffold/header/cards/states, retrofit every active screen, cheap reduce-motion-safe effects | M3 |
| Theme | CR-33 24+ accents, custom HSV/hex, gradient accent, theme modes incl. Light, surface/radius/card/poster options, glass, density, fonts, live preview, contrast tests | M3 |
| Settings | CR-34 manga, novel, player and app settings depth, search, reset section and reset all, persistence tests | M4 |
| Notifications | S14 Notifications list, empty state, local fixture detail links, S87 link | M5 |
| Privacy | S80 Privacy Centre local controls (incognito, Kids Mode summary, clear history/search, cache size, app lock flag) | M5 |
| Library transfer | S84 local library import/export using the validated backup envelope (no file picker dependency) | M5 |
| Tokens | S74 DEV-ONLY mock token/Premium hub; no purchase, no balance authority, Login stays “Not configured” | M5 |
| Polish | Existing S05–S13, S29, S34–S36, S40–S57, S83, S85–S87, S90 checked against the shared design blocks; fill state gaps found in the audit | M3/M5 |

### 1.2 (B) Blocked — do not build

| Area | Blocked because | What the user must provide or decide |
|---|---|---|
| S15–S28 Providers/Sources | Provider, extension and source systems are explicitly deferred; source origin is still Q-103 | A licensed or user-provided source model and the rights decision |
| S31–S33, S62–S63 players | Real playback needs codecs, sources and DRM decisions (Q-53/Q-54/Q-55) | Codec/quality matrix and a lawful playback source |
| S58–S61, S64 TV | TV pairing and relay are Phase 11 (D-TOK-37) | Pairing backend, relay crypto, TV focus spec |
| S72, S73, S78, S79 chat/shared | Deferred by D-TOK-16 | Product decision and backend/moderation design |
| S75, S76, S81 comments/public profile/blocked | Account and moderation backend; Phase 5/6 | Account system and moderation policy |
| S77, S44A sign-in/tracker login | Login must stay “Not configured”; Google/OAuth credentials are Phase 7 | OAuth project, client IDs and redirect URIs |
| S74 real money | Real-money Premium is deferred; only the DEV-ONLY mock UI is in scope | Store products, pricing and legal review |
| S66–S71 Songs/Visuals | Removed by D-TOK-31 | A new product decision |
| S39 Profile editor | Superseded by S90 in Phase 4.1 | — (keep S90) |

---

## 2. Milestones

Each milestone is independently committable, ends with `flutter analyze` 0 issues,
`flutter test` green, a debug APK and an updated `docs/BATCH_A_STATE.md`.

### M1 — `batch A: M1 launch and who's watching`

- CR-25: new two-stroke launch mark built from the supplied X vector; “/” and “\” arrive
  from opposite sides, overshoot, fuse with a 1.0 → 1.08 pop, accent glow ring, 2–3 dp
  shake for 120 ms, one haptic tick, hold, zoom; total 2.2–2.8 s.
- Launch setting becomes `Full / Short / Off` (migrates the old bool).
- Reduce-motion: fade the final X in and out. Warm resume skips the launch.
- CR-26: measured 25–35 % larger gap between You and Add; title 15–20 % smaller and one
  weight step down; tagline `Your Gateway to Endless Fantasies.` as one constant; new
  glass login pill; all backgrounds bundled; profile avatar/name read from the store.
- Tests: state sequence, reduce-motion, warm resume, tagline constant, cold-start profile.

### M2 — `batch A: M2 home, rails and language`

- CR-29: exactly nine rails per type with the requested names; shared filter sheet
  (language, origin, release, sort, chips, reset, empty); filters reused by Search,
  Genres and provider pages.
- CR-30: first-launch content-language sheet (searchable, common first, native names,
  Skip), Settings > Content language, rating badge top-left, language/DUB/SUB badge
  top-right, title suffix `[Hindi]`, applied to every poster surface.
- CR-28: per-profile/per-title progress store (type, position/chapter/page, percent,
  updated), 5–95 % current-type row, Continue Watching/Reading labels, wide cards,
  long-press remove, readers/player write progress, debug seed helper, Kids Mode.
- CR-27: Home order hero → Schedule/Genres → Streaming services (Movies & Series only)
  → Continue Watching → rails; 12 original provider tiles with optional user logos;
  “Streaming services” See All grid and provider pages filtered to the provider's types.
- Tests: rail count/names, filter combinations, every badge case, title suffix,
  progress type scoping, provider filtering, Home order.

### M3 — `batch A: M3 design and theme`

- CR-31: lift avatar/name/bio/stats by 5 % of screen height; banner geometry unchanged;
  layout tests at 1080×2256 and 720×1600.
- CR-32: `docs/DESIGN_AUDIT.md`; shared page scaffold, header, section header, card,
  list tile, chip, sheet, dialog, empty/loading/error, spacing/radius scales; retrofit
  every active screen; press feedback, shared-element list→detail, staggered entrance,
  skeleton, custom pull-to-refresh, scroll-linked effects; all cheap and motion-aware.
- CR-33: 24 named accents + custom HSV/hex + gradient; System/Light/Dark/AMOLED/Dim;
  Glass/Flat/Elevated; Sharp/Default/Round/Extra round; card style; poster aspect and
  corner; glass intensity/tint; text scale and density; bundled font list; badge accent
  switch; live preview card; light-theme contrast tests.
- Tests: layout lift, shared scaffold keys, theme mode/palette, contrast, reset.

### M4 — `batch A: M4 settings`

- CR-34: every listed manga, novel, player and app setting stored and shown; “wired
  later” flags where the player/source does not exist; Settings search and section
  icons; per-section reset and Reset all (library/lists/profile/downloads untouched);
  tests for persistence and reset scope.
- Extra settings only where they earn their place; each logged in
  `docs/BATCH_A_DECISIONS.md`.

### M5 — `batch A: M5 remaining local surfaces`

- S14 Notifications, S80 Privacy Centre, S84 local import/export, S74 DEV-ONLY mock
  token hub, and the state/consistency gaps found in the CR-32 audit.
- No login, no purchase, no network; all fixtures local.

### Verification — `batch A: device checks and report`

- STEP 3 checks per CR and screen, profile APK `MOVEXA_FRAMES` measurements, release
  sanity, captures, `docs/BATCH_A_DEVICE_CHECKS.md`, `docs/BATCH_A_REPORT.md`,
  `docs/SESSION_HANDOFF.md`, final scans.

---

## 3. Visual references

Frames are read-only and never copied. Third-party artwork in them is never bundled.

| Screen / CR | Frames | What is matched | Deliberate difference |
|---|---|---|---|
| S01 / CR-25 | **no launch-animation reference**; S42 U-0205–U-0206, U-0361 for the X mark | Black surface, centred X, kit timing for the zoom | Two-stroke fuse, glow, shake and haptic are new CR-25 behaviour |
| S37 / CR-26 | U-0134 | Title position, round avatars, Add tile, Manage pill, image-to-black fade | Tagline is the CR-26 line, not the reference line; Login pill is added under the tiles |
| S04 / CR-27, CR-28, CR-29 | U-0001–U-0004, U-0017–U-0018, U-0097–U-0103, U-0110–U-0111 | Hero, two quick tiles, Continue row, rails, dock | Streaming services row is new; nine-rail cap supersedes the earlier 12+ |
| S11 / CR-29 | U-0005–U-0006 | 3-column grid, poster proportions | Filter sheet and chips are new |
| S52 / CR-27 | U-0100–U-0101, U-0228 | 3-column provider grid and labels | Original neutral tiles by default; official logos only if the user supplies them |
| S45 / CR-30 | U-0207–U-0208, U-0362–U-0364, U-0381 | Poster card shapes and labels | Rating moves top-left, language/DUB/SUB badge top-right |
| S38 / CR-31 | U-0127, U-0129, U-0135, U-0224–U-0225, U-0275 | Banner, avatar overlap, stats row | Identity block lifted 5 % of screen height; banner untouched |
| S41 / CR-33 | U-0201–U-0204 | Accent cards, theme rows, live preview language | More presets, custom picker, gradient, density and corner controls |
| S40 / CR-34 | U-0136–U-0143, U-0168, U-0209–U-0216, U-0220, U-0276–U-0280, U-0355–U-0360, U-0370–U-0374, U-0383, U-0391–U-0392 | Large title, search, grouped cards, section icons | New settings rows follow the same card language |
| S47 / CR-34 | U-0185–U-0194, U-0336–U-0346, U-0393 | Reading mode, theme, margins, tap zones | Full CR-34 list, including stored “wired later” rows |
| S46 / CR-34 | U-0169–U-0184, U-0306–U-0335 | Player controls and gesture groups | Full CR-34 list, with unsupported rows marked |
| S14 / M5 | U-0217, U-0375 | Empty state only | Local fixture list; no push permission |
| S80 / M5 | U-0218, U-0377–U-0378 | Privacy groups | Local-only controls; account export/delete stay deferred |
| S84 / M5 | **no direct reference** | — | Follow S54's card language |
| S74 / M5 | **no direct reference** | — | DEV-ONLY mock; no purchase surface |
| S91 / CR-27 | U-0100–U-0101, U-0228 (grid language only) | Header, grid rhythm | Provider page is a new screen; content is local mock data |

Screens with **no verified look**: S01 launch animation, S30, S34, S35, S74, S83, S84,
S88, S89, S91. They follow the spec and kit and are flagged in the final report.

---

## 4. Dependencies and order

1. M1 is independent.
2. M2 depends on the shared poster/badge component and the extended mock model.
3. M3's shared blocks land **before** M4 and M5 screens so those screens start on them.
4. M4 depends on the settings model from M3 (theme values) but not on M2.
5. M5 depends on the M3 scaffold and the M4 reset/search patterns.
6. Device verification runs after M5; profile APK first, release sanity second.

## 5. Exit gate

- `flutter analyze` 0 issues; `flutter test` green with at least one guard per CR.
- Debug, profile and arm64 release APKs built; profile/release SHA-256 recorded.
- Every DONE item has a test name or a device capture; everything else is
  UNVERIFIED-ON-DEVICE.
- No secret, keystore, `key.properties`, network call, downloaded asset or third-party
  artwork; kit and `user_assets` originals untouched.
