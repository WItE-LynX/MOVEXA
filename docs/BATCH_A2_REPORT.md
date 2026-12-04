# Batch A2 — report

**Date:** 4 December 2026 (compiled at Batch A3 close; A2 code and evidence
were already committed).
**Task:** `D:\MOVEXA\prompts\batch_a2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
**Baseline:** `c23449b` — `batch A2: baseline`; starting tag `batch-a3-start`
points at the A3 baseline `d1db779`, which includes all A2 code.
**Final A2 code:** `33f4efd` (`M7: device evidence and settings audit notes`)
plus M8 `16ca61d` (`batch A2: M8 CR-46 look fixes and 360 dp corrections`).
**Final verification:** Batch A3 `flutter analyze` 0 / 364 tests; companion
generator check 143 / 2,422 / 53,547,587 B. A3 final APKs are in
`docs/BATCH_A3_REPORT.md`; A2-only build hashes were not preserved separately.

## What shipped

Batch A2 delivered CR-35 through CR-46 on top of Batch A:

- **CR-35** taller hero (0.58 fraction), wide/zoomed posters, clean fades.
- **CR-36** dock is Home, My List, Tokens, Profile + round switcher; Sources
  tab/route removed.
- **CR-37** three launch designs (X, M, Dragon), live preview, Full/Short/Off,
  activity-alias launcher switching.
- **CR-38** catalogue type/origin/language rules, 46 original titles per type,
  no fake language badges on Manga/Novels.
- **CR-39** type-aware filter sheet with counts, active chips, Reset.
- **CR-40** per-rail Mix chips that really filter and persist per session.
- **CR-41** 78 real streaming logos (73 unique brands), optimised, with the
  neutral fallback for five providers without a supplied file.
- **CR-42** full 143-companion library, free Hitori, locked prices, gallery,
  overlay, Settings > Companions, one ticker / bounded decode.
- **CR-43** settings registry and audit, local video player, reader wiring,
  app preferences, reset boundaries.
- **CR-44** Tokens dock tab: balance, earn/cap rules, history, redeem, Premium,
  read-only release state.
- **CR-45** performance pass: stable Home 9.5–14.8 %, My List 0.7 %, route
  settle 12.1 % in M2; final A3 tables 3.3 % / 3.6 % / 11.5 %.
- **CR-46** Home look and the S80/S84/S74/S52/S91/language/filter/Light/Reset/
  profile-lift re-checks; 360 dp corrections.

## Verification

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues (A2 final and A3 final) |
| `flutter test` | 302 at A2 close; 364 at A3 close |
| Companion generator | 143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra |
| Device | Samsung SM-A217F `RZ8N824RNGF`, Android 12, 720 × 1600, 280 dpi, 60 Hz |
| Settings audit | 52 WIRED, 0 WIRED-LATER, 28 REMOVED (registry rows); A3 adds three preference groups |
| Dependencies | `shared_preferences`, `path_provider`, `image_picker`, `video_player 2.14.1`, later A3 `webview_flutter 4.9.0` / `url_launcher 6.3.2` |
| Secrets / keystores | None; `C:\MOVEXA_KEYS` untouched |
| Network at A2 close | None; A3 adds only the AniList/YouTube allowlist |

## Performance (A2 M2 / M8, profile build)

| Scenario | Before (Batch A report) | After A2 M2 stable | Final A3 |
|---|---|---|---|
| Home scroll — janky | 43.4 % | 9.5–14.8 % | 3.3 % median |
| Home scroll — p90 | ≈ 35 ms | 16.6–18.5 ms | 14.16 ms |
| My List — janky | 45.6 % | 0.7 % | 3.6 % |
| My List — p90 | ≈ 35 ms | 13.6 ms | 13.93 ms |
| Home route settle — janky | 57.0 % | 12.1 % | 11.5 % |
| Home route settle — p90 | ≈ 35 ms | 18.2 ms | 17.83 ms |
| Dock collapse | not measured | 7.2–13.4 % | 4.5 % (max 8.5 %) |
| Search | not measured | — | 0.0 % |
| Provider page | not measured | 4.6 % (M8 sample) | 3.2 % |
| Senpai overlay | not measured | 0.7–5.3 % | 4.3 % |
| Title page | new | — | 5.2 % |
| Profile + dance | new | — | 2.8 % |

Build p90 is now 1.4–3.6 ms; raster dominates. Causes fixed: whole-Home rebuild
on hero page change, whole-shell rebuild on dock collapse, scroll-tick setState,
Performance-mode backdrop blur, and eager decode. Remaining: single AniList
poster decode spikes (25.7 % Home, 25.3 % harsh reversal), reported in
`BATCH_A3_DEVICE_CHECKS.md`.

## APKs

The A2 profile/release artifacts were overwritten by Batch A3. The final
A3 artifacts are the current evidence:

| Build | Bytes | SHA-256 |
|---|---:|---|
| Release arm64 | 94,451,990 | `B0BF80AA21FEF0A6CDD7E4C3636FDB4E48946DA9257691991C83A494A76C7696` |
| Profile | 175,687,258 | `EE5B823E3CD473669810776CC774E73A50E4FFF6237D8612DC47B6488378EF05` |
| Debug | 232,522,058 | `B14A7ADB92875629D0CF5B619E6424350FD5D41EA6579BC1AACF6FD5CCC30880` |

## Deviations and judgement calls

A2 decisions are `D-TOK-68`–`D-TOK-86` in `docs\BATCH_A2_DECISIONS.md`.
The main ones: hero fraction 0.58; Hitori free / 142 at 90 tokens; companion
scope and one-ticker decode; logo mapping 78 files → 73 brands; player/reader
settings that require a picker remain MANUAL under the whitelist; profile
lift and 360 dp corrections in M8.

## Status summary

- CR DONE: CR-35 through CR-46, all with tests and device evidence.
- PARTIAL: physical 360 dp/1080 × 2256 sizes are widget-tested only; the
  final three-size check is in the A3 ASK list.
- UNVERIFIED-ON-DEVICE: none new; file pickers, trailer audio, airplane mode
  and reduce-motion timing remain MANUAL by the ADB whitelist.
- A2 STEP 3 document: `docs\BATCH_A2_DEVICE_CHECKS.md`.
- A2 STEP 4 scans: no secrets, no Firebase, no keystores, no network at A2
  close (A3 allowlist now documented), no provider/scraper/resolver, no
  third-party logos beyond the supplied files, no reference-image copying.
  A3's literal scan still finds pre-existing functional colours/sizes in the
  player/reader option palettes and dock chrome (unchanged from `d1db779`);
  A3 added no new literal outside the theme.

## What the user must provide or decide

1. A real source/player backend before player/reader rows marked “wired later”
   can act.
2. Which Movies & Series metadata provider (AniList has none); it needs its own
   key and terms.
3. Optional official logos for the five providers without a supplied file.
4. Account/auth backend if Login, Premium or sync should become real.
5. Confirm 53.5 MB of companion frames is acceptable, or approve the
   reduction proposal in `BATCH_A3_REPORT.md`.
6. A true 360 dp phone and 1080 × 2256 capture device for the physical
   profile-overlap check, or accept the widget assertions.

Batch B is not started.
