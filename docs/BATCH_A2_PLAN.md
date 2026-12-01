# Batch A2 — build plan

**Task:** `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Baseline:** `86c416f`, tag `batch-a-done`; Batch A2 baseline commit `c23449b`.
**Scope:** CR-35 to CR-46, settings that really work, local media player, performance, device proof.
**Rules:** no provider/source system; playback is only a user-picked local file; no network in app
code; no secrets or keystores; `C:\MOVEXA_KEYS` untouched; kit and `user_assets` read-only; every
effect reduce-motion aware and cheap; deferred list unchanged.

## 1. Milestones

| # | Commit | Scope | Main surfaces |
|---|---|---|---|
| M1 | `batch A2: M1 hero dock catalogue` | CR-35, CR-36, CR-38 | S04, shell, S43, S74 tab, S16 removal, catalogue, badges |
| M2 | `batch A2: M2 performance` | CR-45 first pass | Home, My List, shell, recorder |
| M3 | `batch A2: M3 launch animations` | CR-37 | S01, S41, Android aliases |
| M4 | `batch A2: M4 filters and rail chips` | CR-39, CR-40 | S05, S10, S11, S52, S91, S04 |
| M5 | `batch A2: M5 streaming logos` | CR-41 | S04, S52, S91, assets |
| M6 | `batch A2: M6 companions` | CR-42 | S88, shell overlay, S40 |
| M7 | `batch A2: M7 settings player tokens` | CR-43, CR-44 | S29/S31, S34/S35, S40–S57, S74 |
| M8 | `batch A2: M8 home look and performance` | CR-46, CR-45 second pass | All flagged surfaces, report tables |

Each milestone: real local behaviour, loading/empty/error states, shared blocks, tests, `flutter
analyze` 0, `flutter test` green, debug APK, state file update, commit.

## 2. Visual references

Look is decided from the existing reference frames; numbers stay kit/derived.

| Screen | Frames | What is matched | Intentional difference |
|---|---|---|---|
| S04 Home | U-0001, U-0002, U-0003, U-0004, U-0017, U-0018 | hero, quick tiles, rail rhythm, glass dock | taller hero per CR-35; Tokens tab |
| S01 Splash | brand kit + supplied icon art | mark on black, hold, zoom | per-icon V3 choreography; no text glyphs |
| S31 Player | U-0043–U-0075 | controls, scrims, gestures | local file only; no source/quality chrome |
| S34/S35 readers | no verified look (`GAPS.md`) | spec + kit only | sample content; settings must be real |
| S37 Who's watching | kit/login frames | title, tagline, glass pill, tiles | unchanged except launch design choice |
| S43 Navigation | kit dock frame | 4 tabs + switcher | Tokens replaces Sources |
| S52/S91 Streaming | U-0100–U-0101, U-0228 (grid language only) | grid rhythm, header | real user logos; browsing-only line |
| S74 Tokens | no direct reference | S38/S40 cards, S07 rows | dock-tab layout, shared blocks |
| S88 Senpai | no direct reference | spec + kit | real companion gallery and overlay |
| S40 Settings | U-0210–U-0220 range | grouped rows, search | new Companions/App icon rows |
| S80/S84/S74/S52/S91 | Batch A frames/dumps | placement and states | re-check only; no behaviour change |

No reference frame is copied or committed. Third-party artwork stays out of the app.

## 3. M1 detail — small visible fixes and data logic

1. **CR-35 hero:** measure the Schedule/Genres top edge in the current layout (390×844 test size
   and 720×1600 device). Set the hero bottom to that line; move the whole lower list by the same
   amount. Poster art: `BoxFit.cover` + 8–15 % scale (choose 12 %, log) + existing parallax;
   subject kept via alignment. Update the 0.50 layout test and capture on device.
2. **CR-36 dock:** replace Sources with Tokens (S74). New icon, label "Tokens", balance badge.
   Delete `S16` route/screen/stub and every "Sources" tab string/test. Keep Premium in the Profile
   menu. Dock collapse unchanged. S43 preview updated.
3. **CR-38 catalogue:** add `origin`, `format`, `kind`/demographic/colour fields as needed; at
   least 40 original titles per type. Enforce origin rules with a validation test. Restrict
   language badges/suffix/DUB/SUB and the language facet to Anime/Movies & Series. Manga/Novels
   keep translation data only for detail. Update every poster surface.
4. Tests, analyze, debug APK, commit.

## 4. M2 detail — performance first pass

- Extend the frame recorder/profiling if needed; measure build vs raster per scenario.
- Audit `BackdropFilter`, `saveLayer`, `Opacity`, `ShaderMask`, large `ClipRRect`, gradients,
  shadows, shimmer/parallax/Ken Burns, scroll `setState`, eager rails, full-size images.
- Targets: Home scroll, My List scroll, Home route settle ≤15 % janky and p90 ≤1.5× interval.
- Performance mode: Auto/On/Off actually reduces effects; Auto on sustained jank/low RAM.
- Write before/after table; commit. Do not claim a target that is not measured.

## 5. M3 detail — launch animations V3

- Build a sprite/mask split for the supplied X artwork (two diagonal halves, no glyphs).
- Choreography: right/left fly-in, overshoot, fuse, 1.0→1.08 pop, glow, 2–3 dp/120 ms shake, one
  haptic, sparks, exact X frame (golden test), hold, zoom, Who's watching.
- M design and dragon design get distinct fitting animations; no reuse of X choreography.
- Settings > Appearance: design picker with live preview + Replay, Full/Short/Off. Persist.
- Android alias switch best-effort with `PackageManager` + `DONT_KILL_APP`; log reliability.
- Reduce motion fade; warm resume skip. Widget tests + device contact sheets for all three.

## 6. M4 detail — filters and rail chips

- Replace `content_filters.dart` with a type-aware facet model. Data-derived values, counts,
  hidden empties, removable chips, Reset, active count.
- Implement the exact facet sets in CR-39, including Region/India subgroups and the Asian shortcut.
- Rail chips: session state per rail, one line, animated swap, See All combines chips + facets.
- Extend catalogue so every chip/facet has results; tests for contradiction prevention.

## 7. M5 detail — streaming logos

- Script `tools/optimize_streaming_logos.py`: map 78 primary + 21 light variants by fuzzy name,
  optimise with transparency to ~256 px (WebP/PNG), copy to `assets/providers/streaming/`,
  regenerate manifest + ASSET_INDEX, log every mapping/unmatched.
- Provider data follows supplied files; map types sensibly (Crunchyroll anime; general services
  Movies & Series; anime-capable services may include anime). Log decisions.
- Home row, S52 grid and S91 header use real logos on rounded tiles, light/dark-safe backing,
  crisp at 1×/2×/3×. Neutral fallback only when no file.

## 8. M6 detail — companions

- Generate companion catalogue from JSON/README: id, name, source, accent, clips (frames/fps),
  free/locked, mock price. Copy frames to assets via a re-runnable script.
- Custom sprite animator: one ticker, RepaintBoundary, ≤24 fps, display-size decode, lazy load,
  memory log. No new engine dependency unless proven necessary.
- S88 gallery with previews, states, Summon/Dismiss. First companion free; locked use
  `TokenService` mock in debug/profile; release read-only message.
- Global overlay above content/below dialogs, touch-transparent outside sprite; roam/idle/sit/
  sleep, tap/double/long/drag with physics + haptics; hide on launch/Who's watching/player/readers;
  pause in background.
- Settings > Companions: on/off, active, size, speed, area, reactions, screens, idle, fps cap.
- Tests for state, persistence, lock logic, hide rules; device capture.

## 9. M7 detail — settings, local player, tokens tab

- Settings registry + `docs/SETTINGS_AUDIT.md`; static test fails unread keys. Hide dead release
  toggles; dev-only list of hidden settings.
- Local player: system picker for video + optional subtitles, `video_player` (pin, >=14 days old,
  log in `docs/DEPENDENCIES.md`). Wire every real video setting; hide PiP/background if not real.
  Progress feeds Continue Watching.
- Readers: wire every setting to sample content; orientation real; no dead controls.
- App settings: startup type/tab, content language, badges, Kids default, downloads, cache/history
  clear, haptics, animation, performance, text scale, high contrast. App language spec-only hidden.
- S74 Tokens tab per CR-44; mock ledger debug/profile; release read-only; redeem packs and
  Companions shortcut; balance badge in dock.
- Tests for persistence, each setting effect, token scenarios.

## 10. M8 detail — Home and systematic look

- Re-check S80, S84, S74, S52, S91, language sheet, provider/filter sheets, Light theme, Reset all,
  Profile lift; shared scaffold/header/spacing.
- Ensure every tappable has press feedback; animations cheap/consistent; update DESIGN_AUDIT.
- Performance second pass on the final tree; before/after table; release PSS/swipe.
- Device checks, cleanup, report, handoff.

## 11. Dependencies and decisions

- New pub dependency allowed only if needed: exact pin, ≥14 days old, logged. Preferred: no new
  engine; `video_player` is the likely one for CR-43.
- No source/provider/scraper/resolver code, visible or hidden.
- No official logo is drawn; only supplied files. No companion art is redrawn.
- Mock companion prices and provider type assignments are logged in
  `docs/BATCH_A2_DECISIONS.md` and the ASK list.

## 12. Verification

- Unit/widget tests for every CR item and every setting effect.
- Profile APK: MOVEXA_FRAMES + PSS for Home, My List, route settle, dock, Search, provider page,
  Senpai overlay; release arm64 comparison for the 3 heaviest.
- Device checks: three launch designs, hero line/zoom, dock/Tokens, badges per type, origins, rail
  chips, facet sheets, real logos, companion gallery/roaming, local video, reader orientation,
  Reset all, Light theme.
- Report DONE/PARTIAL/UNVERIFIED with evidence; no invented results.
